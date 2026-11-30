import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/local/hive_boxes.dart';
import '../../data/local/models/client.dart';
import '../../data/local/models/profile.dart';
import '../../data/local/models/task.dart';
import '../../data/local/models/work_session.dart';
import '../../data/remote/session_storage.dart';
import 'sync_mappers.dart';

class SyncException implements Exception {
  const SyncException(this.message);
  final String message;

  @override
  String toString() => message;
}

class SyncResult {
  const SyncResult({
    this.pushedTasks = 0,
    this.pushedSessions = 0,
    this.pulledTasks = 0,
    this.pulledSessions = 0,
    this.pulledPersona = 0,
    this.staleAlarmTaskIds = const [],
  });

  final int pushedTasks;
  final int pushedSessions;
  final int pulledTasks;
  final int pulledSessions;
  final int pulledPersona;
  final List<String> staleAlarmTaskIds;

  int get pushed => pushedTasks + pushedSessions;
  int get pulled => pulledTasks + pulledSessions + pulledPersona;
}

String describeSyncError(Object e) {
  final m = e is SyncException ? e.message : e.toString();
  return switch (m) {
    'OFFLINE' => 'Tidak bisa terhubung ke server. Data tetap aman di HP.',
    'SESSION_INVALID' => 'Sesi login kedaluwarsa. Keluar lalu masuk lagi.',
    _ => 'Sinkronisasi gagal: $m',
  };
}

/// Sinkronisasi local-first (PBI-22): Hive = sumber utama, Supabase = salinan online.
class SyncService {
  SyncService({SupabaseClient? client, SessionStorage? storage})
    : _clientOverride = client,
      _storage = storage ?? const SessionStorage();

  final SupabaseClient? _clientOverride;
  final SessionStorage _storage;

  SupabaseClient get _client => _clientOverride ?? Supabase.instance.client;

  static const _metaBox = 'sync_meta';
  static const _chunk = 200;

  Future<Box<String>> _meta() async => Hive.isBoxOpen(_metaBox)
      ? Hive.box<String>(_metaBox)
      : await Hive.openBox<String>(_metaBox);

  Future<dynamic> _rpc(String fn, Map<String, dynamic> params) async {
    try {
      return await _client
          .rpc(fn, params: params)
          .timeout(const Duration(seconds: 12));
    } on PostgrestException catch (e) {
      throw SyncException(e.message);
    } catch (_) {
      throw const SyncException('OFFLINE');
    }
  }

  List<Map<String, dynamic>> _rows(dynamic raw) =>
      (raw as List).cast<Map<String, dynamic>>();

  Future<SyncResult> run(String uid) async {
    final token = await _storage.readToken();
    if (token == null) throw const SyncException('SESSION_INVALID');
    final meta = await _meta();
    String k(String name) => '$uid:$name';

    final pulledPersona = await _syncPersona(uid, token);

    // ------------------------------------------------------------ tugas: dorong
    final tasksBox = Hive.box<Task>(HiveBoxes.tasks);
    final pushTaskCursor = int.tryParse(meta.get(k('push_tasks')) ?? '');
    final dirtyTasks = tasksBox.values
        .where(
          (t) =>
              t.ownerId == uid &&
              (pushTaskCursor == null ||
                  t.updatedAt.toUtc().millisecondsSinceEpoch > pushTaskCursor),
        )
        .toList();
    for (var i = 0; i < dirtyTasks.length; i += _chunk) {
      final part = dirtyTasks.skip(i).take(_chunk).map(taskToJson).toList();
      await _rpc('app_sync_push_tasks', {'p_token': token, 'p_items': part});
    }
    if (dirtyTasks.isNotEmpty) {
      final maxMs = dirtyTasks
          .map((t) => t.updatedAt.toUtc().millisecondsSinceEpoch)
          .reduce((a, b) => a > b ? a : b);
      await meta.put(k('push_tasks'), maxMs.toString());
    }

    // ------------------------------------------------------------ tugas: tarik
    var pulledTasks = 0;
    final staleAlarms = <String>[];
    final taskRows = _rows(
      await _rpc('app_sync_pull_tasks', {
        'p_token': token,
        'p_since': meta.get(k('pull_tasks')),
      }),
    );
    for (final row in taskRows) {
      final id = row['id'] as String;
      final local = tasksBox.get(id);
      if (local != null && local.ownerId != uid) continue;
      final remote = taskFromJson(row, uid);
      if (shouldApplyRemote(local?.updatedAt, remote.updatedAt)) {
        await tasksBox.put(id, remote);
        pulledTasks++;
        if (remote.isDeleted || remote.status != TaskStatus.todo) {
          staleAlarms.add(id);
        }
      }
    }
    if (taskRows.isNotEmpty) {
      await meta.put(
        k('pull_tasks'),
        taskRows.last['server_updated_at'] as String,
      );
    }

    // ------------------------------------------------------------ sesi: dorong
    final sessionsBox = Hive.box<WorkSession>(HiveBoxes.sessions);
    bool mine(WorkSession s) => tasksBox.get(s.taskId)?.ownerId == uid;
    final pushSessionCursor = int.tryParse(meta.get(k('push_sessions')) ?? '');
    final dirtySessions = sessionsBox.values
        .where(
          (s) =>
              s.endedAtUtc != null &&
              mine(s) &&
              (pushSessionCursor == null ||
                  s.updatedAt.toUtc().millisecondsSinceEpoch >
                      pushSessionCursor),
        )
        .toList();
    for (var i = 0; i < dirtySessions.length; i += _chunk) {
      final part = dirtySessions
          .skip(i)
          .take(_chunk)
          .map(sessionToJson)
          .toList();
      await _rpc('app_sync_push_sessions', {'p_token': token, 'p_items': part});
    }
    if (dirtySessions.isNotEmpty) {
      final maxMs = dirtySessions
          .map((s) => s.updatedAt.toUtc().millisecondsSinceEpoch)
          .reduce((a, b) => a > b ? a : b);
      await meta.put(k('push_sessions'), maxMs.toString());
    }

    // ------------------------------------------------------------ sesi: tarik
    var pulledSessions = 0;
    final sessionRows = _rows(
      await _rpc('app_sync_pull_sessions', {
        'p_token': token,
        'p_since': meta.get(k('pull_sessions')),
      }),
    );
    for (final row in sessionRows) {
      final remote = sessionFromJson(row);
      final local = sessionsBox.get(remote.id);
      if (local != null && !mine(local)) continue;
      if (shouldApplyRemote(local?.updatedAt, remote.updatedAt)) {
        await sessionsBox.put(remote.id, remote);
        pulledSessions++;
      }
    }
    if (sessionRows.isNotEmpty) {
      await meta.put(
        k('pull_sessions'),
        sessionRows.last['server_updated_at'] as String,
      );
    }

    return SyncResult(
      pushedTasks: dirtyTasks.length,
      pushedSessions: dirtySessions.length,
      pulledTasks: pulledTasks,
      pulledSessions: pulledSessions,
      pulledPersona: pulledPersona,
      staleAlarmTaskIds: staleAlarms,
    );
  }

  Future<int> _syncPersona(String uid, String token) async {
    var pulled = 0;

    final profileBox = Hive.box<Profile>(HiveBoxes.profile);
    final rawProfile = await _rpc('app_sync_pull_profile', {'p_token': token});
    final remoteProfile = rawProfile == null
        ? null
        : profileFromJson(rawProfile as Map<String, dynamic>, uid);
    final localProfile = profileBox.get(uid);
    if (remoteProfile != null &&
        shouldApplyRemote(localProfile?.updatedAt, remoteProfile.updatedAt)) {
      await profileBox.put(uid, remoteProfile);
      pulled++;
    } else if (localProfile != null &&
        localProfile.role.trim().isNotEmpty &&
        (remoteProfile == null ||
            localProfile.updatedAt.isAfter(remoteProfile.updatedAt))) {
      await _rpc('app_save_profile', {
        'p_token': token,
        'p_role': localProfile.role,
        'p_home_timezone': localProfile.homeTimezone,
        'p_main_currency': localProfile.mainCurrency,
        'p_work_start_minutes': localProfile.workStartMinutes,
        'p_work_end_minutes': localProfile.workEndMinutes,
        'p_challenge_type': localProfile.challengeType,
        'p_challenge_difficulty': localProfile.challengeDifficulty,
        'p_updated_at': localProfile.updatedAt.toUtc().toIso8601String(),
      });
    }

    final clientBox = Hive.box<Client>(HiveBoxes.clients);
    final remoteUpdated = <String, DateTime>{};
    final remoteDeleted = <String>{};
    for (final row in _rows(
      await _rpc('app_sync_pull_clients', {'p_token': token}),
    )) {
      final remote = clientFromJson(row, uid);
      remoteUpdated[remote.id] = remote.updatedAt;
      if (remote.isDeleted) remoteDeleted.add(remote.id);
      final local = clientBox.get(remote.id);
      if (local != null && local.ownerId != uid) continue;
      if (local == null && remote.isDeleted) continue;
      if (shouldApplyRemote(local?.updatedAt, remote.updatedAt)) {
        await clientBox.put(remote.id, remote);
        pulled++;
      }
    }
    final plan = planClientPush(
      clientBox.values.where((c) => c.ownerId == uid).toList(),
      remoteUpdated,
      remoteDeleted,
    );
    for (final c in plan.save) {
      await _rpc('app_save_client', {
        'p_token': token,
        'p_id': c.id,
        'p_name': c.name,
        'p_timezone_id': c.timezoneId,
        'p_hourly_rate': c.hourlyRate,
        'p_currency': c.currency,
        'p_updated_at': c.updatedAt.toUtc().toIso8601String(),
      });
    }
    for (final id in plan.deleteIds) {
      await _rpc('app_delete_client', {'p_token': token, 'p_id': id});
    }
    return pulled;
  }
}
