import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../core/notifications/notification_service.dart';
import '../auth/auth_controller.dart';
import '../earnings/earnings_controller.dart';
import '../profile/profile_controller.dart';
import '../session/session_controller.dart';
import '../tasks/task_controller.dart';
import 'sync_service.dart';

/// Controller GetX untuk sinkronisasi latar belakang antara Hive lokal dan Supabase.
class SyncController extends GetxController {
  SyncController({
    SyncService? service,
    AuthController? auth,
    NotificationService? notifications,
  }) : _service = service ?? Get.find<SyncService>(),
       _auth = auth ?? Get.find<AuthController>(),
       _notifications = notifications ?? Get.find<NotificationService>();

  final SyncService _service;
  final AuthController _auth;
  final NotificationService _notifications;

  final syncing = false.obs;
  final lastSyncAt = Rxn<DateTime>();
  final error = RxnString();
  final lastResult = Rxn<SyncResult>();

  @override
  void onInit() {
    super.onInit();
    ever(_auth.user, (_) => _reset());
  }

  void _reset() {
    syncing.value = false;
    lastSyncAt.value = null;
    error.value = null;
    lastResult.value = null;
  }

  Future<void> sync() async {
    final uid = _auth.currentUserId;
    if (uid == null || syncing.value) return;
    syncing.value = true;
    error.value = null;
    try {
      final result = await _service.run(uid);
      if (_auth.currentUserId != uid) return;
      if (result.pulled > 0) {
        Get.find<ProfileController>().reload();
        Get.find<ClientsController>().reload();
        final tasks = Get.find<TasksController>()..reload();
        Get.find<SessionController>().reload();
        Get.find<EarningsController>().reload();
        if (result.staleAlarmTaskIds.isNotEmpty) {
          try {
            await _notifications.init();
            for (final id in result.staleAlarmTaskIds) {
              await _notifications.cancel(taskAlarmId(id));
            }
          } catch (_) {}
        }
        if (result.pulledTasks > 0) {
          await tasks.resyncAlarms(tasks.tasks);
        }
      }
      lastSyncAt.value = DateTime.now();
      lastResult.value = result;
      error.value = null;
    } catch (e) {
      debugPrint('Sync gagal: $e');
      error.value = describeSyncError(e);
    } finally {
      syncing.value = false;
    }
  }
}
