import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Exception dengan pesan yang sudah ramah untuk pengguna.
class AppException implements Exception {
  const AppException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Menerjemahkan error teknis menjadi pesan yang mudah dipahami pengguna.
/// Pesan asli tetap dicetak ke console agar mudah di-debug.
class ErrorMapper {
  ErrorMapper._();

  static const offlineMessage =
      'Tidak ada koneksi internet. Periksa jaringan kamu lalu coba lagi.';

  static String message(Object error) {
    debugPrint('[DompetSync] $error');

    if (error is AppException) return error.message;
    if (error is AuthException) return _auth(error);
    if (error is PostgrestException) return _postgrest(error);
    if (error is GoogleSignInException) return _google(error);
    if (error is SocketException || error is HandshakeException) {
      return offlineMessage;
    }
    if (error is TimeoutException) {
      return 'Server terlalu lama merespons. Coba beberapa saat lagi.';
    }
    if (isNetworkError(error)) return offlineMessage;
    return 'Terjadi kesalahan. Silakan coba lagi.';
  }

  /// Dipakai untuk membedakan gagal karena offline dengan gagal karena hal lain.
  static bool isNetworkError(Object error) {
    if (error is SocketException ||
        error is HandshakeException ||
        error is TimeoutException) {
      return true;
    }
    final text = error.toString().toLowerCase();
    return text.contains('socketexception') ||
        text.contains('failed host lookup') ||
        text.contains('clientexception') ||
        text.contains('connection refused') ||
        text.contains('network is unreachable') ||
        text.contains('connection closed');
  }

  static String _auth(AuthException e) {
    final msg = e.message.toLowerCase();
    if (isNetworkError(e)) return offlineMessage;
    if (msg.contains('invalid login credentials')) {
      return 'Email atau kata sandi salah.';
    }
    if (msg.contains('already registered') || msg.contains('already exists')) {
      return 'Email ini sudah terdaftar. Silakan masuk.';
    }
    if (msg.contains('email not confirmed')) {
      return 'Email belum dikonfirmasi. Cek kotak masuk email kamu.';
    }
    if (msg.contains('password should be')) {
      return 'Kata sandi minimal 6 karakter.';
    }
    if (msg.contains('rate limit') || e.statusCode == '429') {
      return 'Terlalu banyak percobaan. Tunggu sebentar lalu coba lagi.';
    }
    if (msg.contains('invalid email') || msg.contains('validate email')) {
      return 'Format email tidak valid.';
    }
    if (msg.contains('id token') || msg.contains('nonce')) {
      return 'Login Google ditolak server. Periksa pengaturan provider Google di Supabase.';
    }
    return 'Autentikasi gagal. Silakan coba lagi.';
  }

  static String _postgrest(PostgrestException e) {
    if (e.code == '23505') return 'Data yang sama sudah tersimpan.';
    if (e.code == '42501' || e.message.contains('row-level security')) {
      return 'Kamu tidak punya akses untuk data ini.';
    }
    if (e.code == '42P01' || e.code == 'PGRST205') {
      return 'Tabel database belum dibuat. Jalankan file SQL di folder supabase/migrations.';
    }
    return 'Server sedang bermasalah. Coba beberapa saat lagi.';
  }

  static String _google(GoogleSignInException e) {
    switch (e.code.name) {
      case 'canceled':
        return 'Login Google dibatalkan.';
      case 'clientConfigurationError':
      case 'providerConfigurationError':
        return 'Konfigurasi Google belum benar. Cek Web Client ID dan SHA-1 di Google Cloud.';
      case 'uiUnavailable':
        return 'Jendela login Google tidak bisa dibuka saat ini.';
      default:
        return 'Login Google gagal. Silakan coba lagi.';
    }
  }
}
