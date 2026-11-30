import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../core/image/avatar_thumbnail.dart';
import '../../data/local/models/profile_photo_store.dart';
import '../../data/remote/photo_remote.dart';
import '../auth/auth_controller.dart';

/// Controller GetX untuk foto profil pengguna (disimpan lokal + thumbnail ke server).
class ProfilePhotoController extends GetxController {
  ProfilePhotoController({
    ProfilePhotoStore? store,
    PhotoRemote? remote,
    AuthController? auth,
  }) : _store = store ?? Get.find<ProfilePhotoStore>(),
       _remote = remote ?? Get.find<PhotoRemote>(),
       _auth = auth ?? Get.find<AuthController>();

  final ProfilePhotoStore _store;
  final PhotoRemote _remote;
  final AuthController _auth;

  final photo = Rxn<File>();

  static final _uploaded = <String>{};

  String get _uid {
    final uid = _auth.currentUserId;
    if (uid == null) throw StateError('Belum login.');
    return uid;
  }

  @override
  void onInit() {
    super.onInit();
    reload();
    ever(_auth.user, (_) => reload());
  }

  Future<void> reload() async {
    final uid = _auth.currentUserId;
    if (uid == null) {
      photo.value = null;
      return;
    }
    final file = await _store.find(uid);
    if (_auth.currentUserId != uid) return;
    photo.value = file;
    if (file != null && _uploaded.add(uid)) {
      unawaited(_pushThumbnail(file, uid));
    }
  }

  Future<void> _pushThumbnail(File file, String uid) async {
    try {
      final bytes = await file.readAsBytes();
      final thumb = await compute(buildAvatarThumbnail, bytes);
      if (thumb == null) {
        _uploaded.remove(uid);
        return;
      }
      await _remote.upload(thumb);
    } catch (_) {
      _uploaded.remove(uid);
    }
  }

  Future<void> setFromPath(String path) async {
    final uid = _uid;
    final file = await _store.save(uid, path);
    photo.value = file;
    _uploaded.add(uid);
    unawaited(_pushThumbnail(file, uid));
  }

  Future<void> remove() async {
    final uid = _uid;
    await _store.delete(uid);
    _uploaded.remove(uid);
    photo.value = null;
    unawaited(_remote.delete());
  }
}
