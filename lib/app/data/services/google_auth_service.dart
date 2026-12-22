import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart';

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

  /// Meminta access token untuk scope tertentu (misalnya Gmail read-only).
  ///
  /// [email] adalah akun yang sudah pernah dihubungkan. Token diminta langsung
  /// untuk akun itu, sehingga tidak ada dialog pilih akun setiap kali aplikasi
  /// dibuka. Dialog hanya muncul jika [interactive] true.
  Future<String> accessTokenFor(
    List<String> scopes, {
    required bool interactive,
    String? email,
  }) async {
    _ensureReady();
    var account = email;
    if (account == null) {
      if (!interactive) {
        throw const AppException(
          'Gmail belum terhubung. Buka menu Sinkronisasi Gmail lalu hubungkan.',
        );
      }
      account = (await signIn()).email;
    }

    final existing = await _authorize(scopes, account, prompt: false);
    if (existing != null) return existing;

    if (!interactive) {
      throw const AppException(
        'Izin membaca Gmail belum diberikan. Hubungkan Gmail terlebih dahulu.',
      );
    }
    final granted = await _authorize(scopes, account, prompt: true);
    if (granted == null) {
      throw const AppException('Izin membaca Gmail tidak diberikan.');
    }
    return granted;
  }

  Future<String?> _authorize(
    List<String> scopes,
    String email, {
    required bool prompt,
  }) async {
    final data =
        await GoogleSignInPlatform.instance.clientAuthorizationTokensForScopes(
      ClientAuthorizationTokensForScopesParameters(
        request: AuthorizationRequestDetails(
          scopes: scopes,
          userId: null,
          email: email,
          promptIfUnauthorized: prompt,
        ),
      ),
    );
    return data?.accessToken;
  }

  /// Membuang access token dari cache lokal Google Play Services.
  /// Dipanggil saat API membalas 401, misalnya karena izin dicabut
  /// dari luar aplikasi, supaya permintaan berikutnya mendapat token baru.
  Future<void> clearToken(String accessToken) async {
    try {
      await GoogleSignInPlatform.instance.clearAuthorizationToken(
        ClearAuthorizationTokenParams(accessToken: accessToken),
      );
    } catch (e) {
      debugPrint('[GoogleAuth] gagal menghapus token: $e');
    }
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

  /// Mencabut semua izin (termasuk Gmail) dari aplikasi ini.
  Future<void> disconnect() async {
    if (!_initialized) return;
    try {
      await _signIn.disconnect();
    } catch (e) {
      debugPrint('[GoogleAuth] gagal disconnect: $e');
    }
    _account = null;
  }
}
