import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../sync/sync_controller.dart';
import 'persona_setup_page.dart';
import 'profile_controller.dart';

/// Memaksa pengguna mengisi User Persona sebelum masuk ke aplikasi.
/// Jika profil sudah ada di Hive (offline-first), langsung masuk tanpa menunggu sinkron.
class PersonaGate extends StatelessWidget {
  const PersonaGate({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final profileCtrl = Get.find<ProfileController>();
    final syncCtrl = Get.find<SyncController>();

    return Obx(() {
      final profile = profileCtrl.profile.value;
      if (profile == null || profile.role.trim().isEmpty) {
        final waitingFirstSync =
            syncCtrl.syncing.value &&
            syncCtrl.lastSyncAt.value == null &&
            syncCtrl.error.value == null;
        if (waitingFirstSync) {
          return const Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Menyiapkan akun…'),
                ],
              ),
            ),
          );
        }
        return const PersonaSetupPage(onboarding: true);
      }
      return child;
    });
  }
}
