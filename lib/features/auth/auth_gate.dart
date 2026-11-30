import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'auth_controller.dart';
import 'login_page.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final auth = Get.find<AuthController>();
    return Obx(() {
      if (auth.isRestoring.value) {
        return const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        );
      }
      return auth.user.value == null ? const LoginPage() : child;
    });
  }
}
