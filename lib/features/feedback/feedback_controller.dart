import 'dart:typed_data';

import 'package:get/get.dart';

import '../../data/local/models/feedback_entry.dart';
import '../../data/remote/photo_remote.dart';
import '../../data/repositories/feedback_repository.dart';
import '../auth/auth_controller.dart';

/// Controller GetX untuk daftar Kesan & Pesan serta foto penulisnya.
class FeedbackController extends GetxController {
  FeedbackController({
    FeedbackRepository? repository,
    PhotoRemote? photoRemote,
    AuthController? auth,
  }) : _repo = repository ?? Get.find<FeedbackRepository>(),
       _photoRemote = photoRemote ?? Get.find<PhotoRemote>(),
       _auth = auth ?? Get.find<AuthController>();

  final FeedbackRepository _repo;
  final PhotoRemote _photoRemote;
  final AuthController _auth;

  final entries = <FeedbackEntry>[].obs;
  final photos = <String, Uint8List>{}.obs;
  final isLoading = false.obs;
  final error = RxnString();

  @override
  void onInit() {
    super.onInit();
    refreshList();
    ever(_auth.user, (_) => refreshList());
  }

  Future<void> refreshList() async {
    final uid = _auth.currentUserId;
    if (uid == null) {
      entries.clear();
      photos.clear();
      error.value = null;
      isLoading.value = false;
      return;
    }
    isLoading.value = true;
    error.value = null;
    try {
      final list = await _repo.list();
      if (_auth.currentUserId != uid) return;
      entries.assignAll(list);
      final fetchedPhotos = await _photoRemote.fetchForFeedbacks();
      if (_auth.currentUserId != uid) return;
      photos.assignAll(fetchedPhotos);
    } on FeedbackException catch (e) {
      error.value = e.message;
    } catch (_) {
      error.value = 'Gagal memuat pesan.';
    } finally {
      isLoading.value = false;
    }
  }

  /// Mengembalikan pesan error, atau null bila berhasil.
  Future<String?> create(String impression, String message) =>
      _mutate(() => _repo.create(impression: impression, message: message));

  Future<String?> edit(String id, String impression, String message) => _mutate(
    () => _repo.update(id: id, impression: impression, message: message),
  );

  Future<String?> delete(String id) => _mutate(() => _repo.delete(id));

  Future<String?> _mutate(Future<void> Function() action) async {
    try {
      await action();
    } on FeedbackException catch (e) {
      return e.message;
    }
    await refreshList();
    return null;
  }
}
