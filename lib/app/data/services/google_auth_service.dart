import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../core/config/env.dart';
import '../../core/utils/app_exception.dart';

/// Pembungkus google_sign_in (versi 7) agar mudah dipakai controller lain.
class GoogleAuthService extends GetxService {
  final GoogleSignIn _signIn = GoogleSignIn.instance;

  GoogleSignInAccount? _account;
  bool _initialized = false;

  GoogleSignInAccount? get account => _account;
  bool get isConfigured => Env.googleWebClientId.isNotEmpty;

  Future<GoogleAuthService> init() async {
    if (!isConfigured) return this;
    try {
      await _signIn.initialize(serverClientId: Env.googleWebClientId);
      _initialized = true;
    } catch (e) {
      debugPrint('[GoogleAuth] gagal inisialisasi: $e');
    }
    return this;
  }

  void _ensureReady() {
    if (!isConfigured) {
      throw const AppException(
        'Login Google belum dikonfigurasi. Isi GOOGLE_WEB_CLIENT_ID terlebih dahulu (lihat docs/SETUP.md).',
      );
    }
    if (!_initialized) {
      throw const AppException(
        'Layanan Google belum siap. Tutup aplikasi lalu buka kembali.',
      );
    }
  }

  /// Menampilkan pemilih akun Google.
  Future<GoogleSignInAccount> signIn() async {
    _ensureReady();
    final account = await _signIn.authenticate(
      scopeHint: const ['email', 'profile'],
    );
    _account = account;
    return account;
  }

  Future<void> signOut() async {
    if (!_initialized) return;
    try {
      await _signIn.signOut();
    } catch (e) {
      debugPrint('[GoogleAuth] gagal sign out: $e');
    }
    _account = null;
  }
}
