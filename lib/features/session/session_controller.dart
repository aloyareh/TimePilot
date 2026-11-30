import 'dart:async';

import 'package:get/get.dart';
import 'package:uuid/uuid.dart';

import '../../core/notifications/notification_service.dart';
import '../../data/local/models/task.dart';
import '../../data/local/models/work_session.dart';
import '../../data/repositories/task_repository.dart';
import '../../data/repositories/work_session_repository.dart';
import '../auth/auth_controller.dart';
import '../sync/sync_controller.dart';
import '../tasks/task_controller.dart';

/// Menit terlambat = selisih (dibulatkan ke bawah) antara mulai sesi dan jadwal.
/// Mulai sebelum/tepat jadwal = 0.
int computeLateMinutes({
  required DateTime startedUtc,
  required DateTime scheduledUtc,
}) {
  if (!startedUtc.isAfter(scheduledUtc)) return 0;
  return startedUtc.difference(scheduledUtc).inMinutes;
}

/// "01:05:09". Durasi negatif dianggap nol.
String formatHms(Duration d) {
  final x = d.isNegative ? Duration.zero : d;
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(x.inHours)}:${two(x.inMinutes.remainder(60))}:${two(x.inSeconds.remainder(60))}';
}

/// Controller GetX untuk sesi kerja yang sedang berjalan dan status tantangan yang sudah selesai.
class SessionController extends GetxController {
  SessionController({
    WorkSessionRepository? sessionRepository,
    TaskRepository? taskRepository,
    TasksController? tasksController,
    NotificationService? notifications,
    AuthController? auth,
    SyncController? sync,
  }) : _repo = sessionRepository ?? Get.find<WorkSessionRepository>(),
       _taskRepo = taskRepository ?? Get.find<TaskRepository>(),
       _tasks = tasksController ?? Get.find<TasksController>(),
       _notifications = notifications ?? Get.find<NotificationService>(),
       _auth = auth ?? Get.find<AuthController>(),
       _sync = sync ?? Get.find<SyncController>();

  final WorkSessionRepository _repo;
  final TaskRepository _taskRepo;
  final TasksController _tasks;
  final NotificationService _notifications;
  final AuthController _auth;
  final SyncController _sync;

  final activeSession = Rxn<WorkSession>();
  final clearedChallenges = <String>{}.obs;
  final sessionRevision = 0.obs;

  @override
  void onInit() {
    super.onInit();
    reload();
    ever(_auth.user, (_) => reload());
  }

  void reload() {
    final uid = _auth.currentUserId;
    if (uid == null) {
      activeSession.value = null;
      return;
    }
    WorkSession? found;
    for (final s in _repo.getAll()) {
      if (s.endedAtUtc != null) continue;
      if (_taskRepo.getById(s.taskId)?.ownerId == uid) {
        found = s;
        break;
      }
    }
    activeSession.value = found;
  }

  Future<WorkSession> start(Task task) async {
    if (activeSession.value != null) {
      throw StateError('Masih ada sesi yang berjalan.');
    }
    final now = DateTime.now().toUtc();
    final session = WorkSession(
      id: const Uuid().v4(),
      taskId: task.id,
      clientId: task.clientId,
      startedAtUtc: now,
      lateMinutes: computeLateMinutes(
        startedUtc: now,
        scheduledUtc: task.deadlineUtc,
      ),
      updatedAt: now,
    );
    await _repo.save(session);
    await _tasks.setStatus(task, TaskStatus.inProgress);
    activeSession.value = session;
    return session;
  }

  /// Mengakhiri sesi, menyimpan durasi ke Hive, dan menandai tugas selesai.
  Future<WorkSession> stop({bool markDone = true}) async {
    final s = activeSession.value;
    if (s == null) throw StateError('Tidak ada sesi yang berjalan.');
    final now = DateTime.now().toUtc();
    final finished = WorkSession(
      id: s.id,
      taskId: s.taskId,
      clientId: s.clientId,
      startedAtUtc: s.startedAtUtc,
      endedAtUtc: now,
      durationSeconds: now.difference(s.startedAtUtc).inSeconds,
      lateMinutes: s.lateMinutes,
      updatedAt: now,
    );
    await _repo.save(finished);
    activeSession.value = null;
    sessionRevision.value++;
    clearedChallenges.remove(s.taskId);
    if (markDone) {
      final task = _taskRepo.getById(s.taskId);
      if (task != null) {
        await _tasks.setStatus(task, TaskStatus.done);
      }
    }
    unawaited(_sync.sync());
    return finished;
  }

  /// Dipanggil saat tantangan sukses: membuka Start dan mematikan alarm yang berbunyi.
  Future<void> clearChallenge(String taskId) async {
    clearedChallenges.add(taskId);
    try {
      await _notifications.init();
      await _notifications.cancel(taskAlarmId(taskId));
    } catch (_) {}
  }

  void resetChallenge(String taskId) => clearedChallenges.remove(taskId);
}
