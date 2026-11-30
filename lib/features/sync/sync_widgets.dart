import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/theme/app_theme.dart';
import 'sync_controller.dart';

/// Pembungkus layar utama untuk menjalankan sinkronisasi otomatis secara non-blocking
/// di latar belakang saat masuk dan saat aplikasi kembali dibuka.
class SyncLifecycle extends StatefulWidget {
  const SyncLifecycle({super.key, required this.child});

  final Widget child;

  @override
  State<SyncLifecycle> createState() => _SyncLifecycleState();
}

class _SyncLifecycleState extends State<SyncLifecycle>
    with WidgetsBindingObserver {
  DateTime? _last;
  Timer? _timer;
  bool _foreground = true;

  SyncController get _sync => Get.find<SyncController>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _auto());
    _timer = Timer.periodic(const Duration(seconds: 20), (_) => _tick());
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (_foreground) _auto();
  }

  void _tick() {
    if (!_foreground) return;
    if (_sync.syncing.value) return;
    final lastAt = _sync.lastSyncAt.value;
    final age = lastAt == null
        ? const Duration(days: 1)
        : DateTime.now().difference(lastAt);
    if (_sync.error.value != null || age >= const Duration(minutes: 2)) {
      _last = DateTime.now();
      _sync.sync();
    }
  }

  void _auto() {
    final now = DateTime.now();
    if (_last != null && now.difference(_last!) < const Duration(seconds: 30)) {
      return;
    }
    _last = now;
    _sync.sync();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Tombol sinkron manual untuk AppBar dengan ikon status.
class SyncStatusButton extends StatelessWidget {
  const SyncStatusButton({super.key});

  @override
  Widget build(BuildContext context) {
    final sync = Get.find<SyncController>();
    return Obx(() {
      if (sync.syncing.value) {
        return const Padding(
          padding: EdgeInsets.all(14),
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        );
      }
      final err = sync.error.value;
      return IconButton(
        icon: Icon(
          err != null ? Icons.cloud_off_outlined : Icons.cloud_done_outlined,
          color: err != null ? AppColors.warning : null,
        ),
        tooltip: err ?? 'Sinkronkan sekarang',
        onPressed: sync.sync,
      );
    });
  }
}
