import 'package:get/get.dart';

import '../../data/models/app_user.dart';
import '../../data/repositories/auth_repository.dart';

/// Controller GetX untuk status autentikasi pengguna (login, register, logout, restore offline).
class AuthController extends GetxController {
  AuthController({AuthRepository? repository})
    : _repo = repository ?? Get.find<AuthRepository>();

  final AuthRepository _repo;

  final user = Rxn<AppUser>();
  final isRestoring = true.obs;

  String? get currentUserId => user.value?.id;

  @override
  void onInit() {
    super.onInit();
    restoreSession();
  }

  Future<void> restoreSession() async {
    isRestoring.value = true;
    try {
      user.value = await _repo.restoreSession();
    } catch (_) {
      user.value = null;
    } finally {
      isRestoring.value = false;
    }
  }

  Future<String?> login(String username, String password) =>
      _run(() => _repo.login(username: username, password: password));

  Future<String?> register(
    String username,
    String password,
    String? fullName,
  ) => _run(
    () => _repo.register(
      username: username,
      password: password,
      fullName: fullName,
    ),
  );

  Future<void> logout() async {
    await _repo.logout();
    user.value = null;
  }

  Future<String?> _run(Future<AppUser> Function() action) async {
    try {
      user.value = await action();
      return null;
    } on AuthException catch (e) {
      return e.message;
    }
  }
}
