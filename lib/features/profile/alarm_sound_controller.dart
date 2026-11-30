import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../core/notifications/alarm_sound.dart';
import '../../core/notifications/notification_service.dart';
import '../tasks/task_controller.dart';

/// Controller GetX untuk pengaturan suara alarm di perangkat.
class AlarmSoundController extends GetxController {
  AlarmSoundController({
    AlarmSoundStore? store,
    NotificationService? notifications,
    TasksController? tasks,
  }) : _store = store ?? Get.find<AlarmSoundStore>(),
       _notifications = notifications ?? Get.find<NotificationService>(),
       _tasks = tasks ?? Get.find<TasksController>();

  final AlarmSoundStore _store;
  final NotificationService _notifications;
  final TasksController _tasks;

  final sound = Rxn<AlarmSound>();

  @override
  void onInit() {
    super.onInit();
    _load();
  }

  Future<void> _load() async {
    sound.value = await _store.read();
  }

  /// Mengembalikan pesan error, atau null bila berhasil/dibatalkan.
  Future<String?> importSound() async {
    try {
      final picked = await AlarmSoundChannel.pickAndImport();
      if (picked == null) return null;
      final old = sound.value;
      await _apply(picked);
      if (old != null) await AlarmSoundChannel.remove(old.uri);
      return null;
    } on PlatformException catch (e) {
      return e.message ?? 'Gagal mengimpor suara.';
    } catch (_) {
      return 'Gagal mengimpor suara.';
    }
  }

  Future<void> reset() async {
    final old = sound.value;
    await _apply(null);
    if (old != null) await AlarmSoundChannel.remove(old.uri);
  }

  Future<void> _apply(AlarmSound? next) async {
    await _store.write(next);
    await _notifications.init();
    _notifications.setSound(next);
    sound.value = next;
    await _tasks.resyncAlarms(_tasks.tasks);
  }
}
