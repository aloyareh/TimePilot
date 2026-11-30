import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../features/auth/auth_controller.dart';
import '../../features/feedback/feedback_page.dart';
import '../../features/profile/profile_page.dart';
import '../../features/tasks/task_list_page.dart';
import '../theme/app_theme.dart';

class MainShellController extends GetxController {
  final index = 0.obs;

  void selectTab(int i) => index.value = i;
}

/// Kerangka utama aplikasi (PBI-05): Bottom Navigation 4 menu.
/// Home | Kesan Pesan | Profile | Logout
class MainShell extends StatelessWidget {
  const MainShell({super.key});

  static const _logoutIndex = 3;

  static const _pages = <Widget>[
    TaskListPage(), // Home (dashboard)
    FeedbackPage(), // Kesan Pesan
    ProfilePage(), // Profile
  ];

  Future<void> _confirmLogout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.logout_rounded, color: AppColors.error),
        title: const Text('Keluar dari akun?'),
        content: const Text(
          'Sesi di perangkat ini akan dihapus dan kamu kembali ke layar login.',
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              minimumSize: const Size(96, 44),
            ),
            onPressed: () => Get.back(result: true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await Get.find<AuthController>().logout();
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<MainShellController>();
    return Obx(
      () => Scaffold(
        body: IndexedStack(index: ctrl.index.value, children: _pages),
        bottomNavigationBar: NavigationBar(
          selectedIndex: ctrl.index.value,
          onDestinationSelected: (i) {
            if (i == _logoutIndex) {
              _confirmLogout(context);
              return;
            }
            ctrl.selectTab(i);
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'Home',
              tooltip: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.rate_review_outlined),
              selectedIcon: Icon(Icons.rate_review_rounded),
              label: 'Kesan Pesan',
              tooltip: 'Kesan Pesan',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded),
              label: 'Profile',
              tooltip: 'Profile',
            ),
            NavigationDestination(
              icon: Icon(Icons.logout_rounded),
              label: 'Logout',
              tooltip: 'Keluar dari akun',
            ),
          ],
        ),
      ),
    );
  }
}
