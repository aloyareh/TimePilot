import 'package:get/get.dart';

import '../../core/currency/currency_service.dart';
import '../../core/time/time_service.dart';
import '../../data/local/models/profile.dart';
import '../../data/remote/persona_remote.dart';
import '../../data/repositories/profile_repository.dart';
import '../auth/auth_controller.dart';

/// Controller GetX untuk profil (User Persona) pengguna yang sedang login.
/// null = belum mengisi persona -> PersonaGate menampilkan layar onboarding.
class ProfileController extends GetxController {
  ProfileController({
    ProfileRepository? repository,
    PersonaRemote? remote,
    AuthController? auth,
  }) : _repo = repository ?? Get.find<ProfileRepository>(),
       _remote = remote ?? Get.find<PersonaRemote>(),
       _auth = auth ?? Get.find<AuthController>();

  final ProfileRepository _repo;
  final PersonaRemote _remote;
  final AuthController _auth;

  final profile = Rxn<Profile>();

  String get homeZone => profile.value?.homeTimezone ?? AppZones.wib;

  @override
  void onInit() {
    super.onInit();
    reload();
    ever(_auth.user, (_) => reload());
  }

  void reload() {
    final userId = _auth.currentUserId;
    profile.value = userId == null ? null : _repo.getByUserId(userId);
  }

  /// Simpan pekerjaan & zona waktu rumah ke Hive dan kirim best-effort ke server.
  Future<void> save({
    required String role,
    required String homeTimezone,
  }) async {
    final userId = _auth.currentUserId;
    if (userId == null) {
      throw StateError('Belum login.');
    }
    final old = profile.value;
    final updated = Profile(
      id: userId,
      role: role.trim(),
      homeTimezone: homeTimezone,
      mainCurrency: old?.mainCurrency ?? Currencies.idr,
      workStartMinutes: old?.workStartMinutes ?? 9 * 60,
      workEndMinutes: old?.workEndMinutes ?? 17 * 60,
      challengeType: old?.challengeType ?? ChallengeType.shake,
      challengeDifficulty: old?.challengeDifficulty ?? 1,
      updatedAt: DateTime.now().toUtc(),
    );
    await _repo.save(updated);
    profile.value = updated;
    _remote.pushProfile(updated);
  }
}
