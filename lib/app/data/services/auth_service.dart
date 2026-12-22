import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/utils/app_exception.dart';
import 'google_auth_service.dart';

/// Autentikasi pengguna lewat Supabase Auth.
/// Sesi disimpan otomatis oleh supabase_flutter sehingga pengguna
/// tidak perlu login ulang setelah aplikasi ditutup.
class AuthService extends GetxService {
  SupabaseClient get _client => Supabase.instance.client;
  GoogleAuthService get _google => Get.find<GoogleAuthService>();

  final user = Rxn<User>();
  StreamSubscription<AuthState>? _subscription;

  @override
  void onInit() {
    super.onInit();
    user.value = _client.auth.currentUser;
    _subscription = _client.auth.onAuthStateChange.listen(
      (state) => user.value = state.session?.user,
      onError: (Object e) => debugPrint('[Auth] $e'),
    );
  }

  @override
  void onClose() {
    _subscription?.cancel();
    super.onClose();
  }

  bool get isLoggedIn => _client.auth.currentSession != null;
  String get userId => _client.auth.currentUser?.id ?? '';
  String get email => user.value?.email ?? '';

  String get displayName {
    final meta = user.value?.userMetadata;
    final name = (meta?['full_name'] ?? meta?['name'])?.toString();
    if (name != null && name.trim().isNotEmpty) return name.trim();
    return email.isEmpty ? 'Pengguna' : email.split('@').first;
  }

  String? get avatarUrl {
    final meta = user.value?.userMetadata;
    return (meta?['avatar_url'] ?? meta?['picture'])?.toString();
  }

  bool get isGoogleAccount =>
      user.value?.appMetadata['provider']?.toString() == 'google';

  Future<void> signInWithEmail(String email, String password) async {
    await _client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
  }

  /// Mengembalikan true jika langsung mendapat sesi.
  /// Mengembalikan false jika Supabase meminta konfirmasi email dulu.
  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final res = await _client.auth.signUp(
      email: email.trim(),
      password: password,
      data: {'full_name': name.trim()},
    );
    return res.session != null;
  }

  Future<void> signInWithGoogle() async {
    final account = await _google.signIn();
    final idToken = account.authentication.idToken;
    if (idToken == null) {
      throw const AppException(
        'Google tidak mengirim ID token. Pastikan Web Client ID sudah benar.',
      );
    }
    final authorization = await account.authorizationClient
        .authorizationForScopes(const ['email', 'profile']);
    await _client.auth.signInWithIdToken(
      provider: OAuthProvider.google,
      idToken: idToken,
      accessToken: authorization?.accessToken,
    );
  }

  Future<void> updateName(String name) async {
    final res = await _client.auth.updateUser(
      UserAttributes(data: {'full_name': name.trim()}),
    );
    user.value = res.user ?? user.value;
  }

  Future<void> signOut() async {
    await _google.signOut();
    try {
      await _client.auth.signOut();
    } catch (e) {
      // Tetap hapus sesi lokal walaupun sedang offline.
      debugPrint('[Auth] sign out online gagal: $e');
      await _client.auth.signOut(scope: SignOutScope.local);
    }
  }
}
