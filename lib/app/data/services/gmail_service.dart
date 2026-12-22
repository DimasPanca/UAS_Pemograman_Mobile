import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;

import '../../core/utils/app_exception.dart';
import '../parsers/bca_email_parser.dart';
import 'gmail_quota.dart';
import 'google_auth_service.dart';
import 'storage_service.dart';

/// Satu email yang sudah diambil dari Gmail API.
class GmailMessage {
  const GmailMessage({
    required this.id,
    required this.from,
    required this.subject,
    required this.receivedAt,
    required this.body,
  });

  final String id;
  final String from;
  final String subject;
  final DateTime receivedAt;
  final String body;
}

/// Akses Gmail API (read-only) untuk mengambil email notifikasi BCA.
class GmailService extends GetxService {
  GmailService({
    http.Client? client,
    GmailQuota? quota,
    Future<void> Function(Duration)? sleep,
  })  : _client = client ?? http.Client(),
        _quota = quota ?? GmailQuota(),
        _sleep = sleep ?? Future<void>.delayed;

  final http.Client _client;
  final GmailQuota _quota;
  final Future<void> Function(Duration) _sleep;

  /// Dipanggil saat permintaan harus menunggu kuota Gmail.
  void Function(Duration wait)? onWait;

  static const scope = 'https://www.googleapis.com/auth/gmail.readonly';
  static const _host = 'gmail.googleapis.com';
  static const _basePath = '/gmail/v1/users/me';
  static const _timeout = Duration(seconds: 20);

  // Biaya kuota per permintaan, sesuai dokumentasi Gmail API.
  static const _profileUnits = 1;
  static const _listUnits = 5;
  static const _messageUnits = 60;

  /// Jeda percobaan ulang: 1, 2, 4, 8, 16, 32 detik. Totalnya lebih dari satu
  /// menit, sehingga kuota per menit pasti sudah terisi lagi.
  static const _maxRetries = 6;

  /// Saat jaringan putus, cukup dua kali supaya pengguna cepat diberi tahu.
  static const _maxNetworkRetries = 2;

  static const _quotaReasons = {
    'RATE_LIMIT_EXCEEDED',
    'rateLimitExceeded',
    'userRateLimitExceeded',
  };

  /// Query pencarian Gmail untuk email transaksi myBCA.
  static const bcaQuery = '{from:bca.co.id from:klikbca.com} "myBCA"';

  static const _kEmail = 'gmail_connected_email';
  static const _kLastSync = 'gmail_last_sync_ms';
  static const _kProcessed = 'gmail_processed_ids';
  static const _kParser = 'gmail_parser_version';

  GoogleAuthService get _google => Get.find<GoogleAuthService>();
  StorageService get _storage => Get.find<StorageService>();

  final connectedEmail = RxnString();
  final lastSync = Rxn<DateTime>();

  GmailService init() {
    connectedEmail.value = _storage.getString(_kEmail);
    if (_storage.getInt(_kParser) != BcaEmailParser.version) {
      // Parser diperbarui: baca ulang dari awal. Transaksi yang sudah
      // tercatat tidak ganda karena nomor referensinya sama.
      _storage
        ..remove(_kLastSync)
        ..remove(_kProcessed)
        ..setInt(_kParser, BcaEmailParser.version);
      return this;
    }
    final ms = _storage.getInt(_kLastSync);
    lastSync.value = ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
    return this;
  }

  bool get isConnected => connectedEmail.value != null;

  /// Meminta izin baca Gmail. Menampilkan dialog Google.
  /// Token langsung diuji ke Gmail supaya token lama yang sudah dicabut
  /// tidak membuat status terlihat terhubung padahal tidak.
  Future<String> connect() async {
    final token = await accessToken(interactive: true);
    await _getJson(
      Uri.https(_host, '$_basePath/profile'),
      token,
      units: _profileUnits,
      interactive: true,
    );
    final email = _google.account?.email ?? 'Akun Google';
    await _storage.setString(_kEmail, email);
    connectedEmail.value = email;
    return email;
  }

  Future<void> disconnect() async {
    await _storage.remove(_kEmail);
    await _storage.remove(_kLastSync);
    await _storage.remove(_kProcessed);
    connectedEmail.value = null;
    lastSync.value = null;
  }

  Future<String> accessToken({required bool interactive}) =>
      _google.accessTokenFor(
        const [scope],
        interactive: interactive,
        email: connectedEmail.value,
      );

  /// Menandai impor selesai. [found] adalah semua email dalam rentang
  /// pencarian. Catatan email di luar rentang itu tidak dibutuhkan lagi.
  Future<void> markSynced(DateTime at, Iterable<String> found) async {
    if (!isConnected) return;
    await _storage.setString(
      _kProcessed,
      processedIds.intersection(found.toSet()).join(','),
    );
    await _storage.setInt(_kLastSync, at.millisecondsSinceEpoch);
    lastSync.value = at;
  }

  /// Email yang sudah selesai dibaca. Dipakai untuk melanjutkan impor yang
  /// terputus, dan supaya transaksi yang dihapus pengguna tidak muncul lagi.
  Set<String> get processedIds =>
      (_storage.getString(_kProcessed) ?? '')
          .split(',')
          .where((id) => id.isNotEmpty)
          .toSet();

  Future<void> markProcessed(Iterable<String> ids) async {
    if (!isConnected) return;
    await _storage.setString(
      _kProcessed,
      {...processedIds, ...ids}.join(','),
    );
  }

  /// Mengambil daftar id email yang cocok dengan query, setelah tanggal [after].
  Future<List<String>> listMessageIds({
    required String token,
    required DateTime after,
  }) async {
    final ids = <String>[];
    String? pageToken;
    final afterSeconds = after.millisecondsSinceEpoch ~/ 1000;

    do {
      final uri = Uri.https(_host, '$_basePath/messages', {
        'q': '$bcaQuery after:$afterSeconds',
        'maxResults': '100',
        'pageToken': ?pageToken,
      });
      final json = await _getJson(uri, token, units: _listUnits);
      final messages = (json['messages'] as List?) ?? const [];
      for (final m in messages) {
        ids.add((m as Map)['id'] as String);
      }
      pageToken = json['nextPageToken'] as String?;
    } while (pageToken != null);

    return ids;
  }

  Future<GmailMessage> getMessage(String id, String token) async {
    final uri = Uri.https(_host, '$_basePath/messages/$id', {'format': 'full'});
    final json = await _getJson(uri, token, units: _messageUnits);
    final payload = Map<String, dynamic>.from(json['payload'] as Map);

    String header(String name) {
      final headers = (payload['headers'] as List?) ?? const [];
      for (final h in headers) {
        final map = h as Map;
        if ((map['name'] as String).toLowerCase() == name) {
          return map['value'] as String? ?? '';
        }
      }
      return '';
    }

    final internalMs = int.tryParse('${json['internalDate']}') ??
        DateTime.now().millisecondsSinceEpoch;

    return GmailMessage(
      id: id,
      from: header('from'),
      subject: header('subject'),
      receivedAt: DateTime.fromMillisecondsSinceEpoch(internalMs, isUtc: true),
      body: extractBody(payload),
    );
  }

  /// Mengambil isi email (utamakan HTML, lalu teks biasa).
  static String extractBody(Map<String, dynamic> payload) {
    String? html;
    String? plain;

    void walk(Map<String, dynamic> part) {
      final mime = (part['mimeType'] as String?) ?? '';
      final body = part['body'] as Map?;
      final data = body?['data'] as String?;
      if (data != null && data.isNotEmpty) {
        final decoded = _decodeBase64Url(data);
        if (mime == 'text/html') {
          html ??= decoded;
        } else if (mime == 'text/plain') {
          plain ??= decoded;
        }
      }
      final parts = part['parts'] as List?;
      if (parts != null) {
        for (final p in parts) {
          walk(Map<String, dynamic>.from(p as Map));
        }
      }
    }

    walk(payload);
    return html ?? plain ?? '';
  }

  static String _decodeBase64Url(String data) {
    final bytes = base64Url.decode(base64Url.normalize(data));
    return utf8.decode(bytes, allowMalformed: true);
  }

  /// Token pengganti untuk token yang ditolak Gmail (401) dalam sesi ini,
  /// supaya pemanggil yang masih memegang token lama ikut memakai yang baru.
  String? _staleToken;
  String? _freshToken;

  /// Mengirim permintaan dengan memperhatikan kuota, lalu mencoba ulang
  /// dengan jeda yang makin panjang jika kuota habis atau server terganggu.
  Future<http.Response> _send(Uri uri, String token, int units) async {
    for (var attempt = 0;; attempt++) {
      await _quota.acquire(units, onWait: onWait);
      try {
        final res = await _client
            .get(uri, headers: {'Authorization': 'Bearer $token'})
            .timeout(_timeout);
        if (attempt >= _maxRetries || !_isTemporary(res)) return res;
      } on TimeoutException {
        if (attempt >= _maxNetworkRetries) {
          throw const AppException(
            'Gmail terlalu lama merespons. Coba lagi nanti.',
          );
        }
      } catch (e) {
        if (attempt >= _maxNetworkRetries || !ErrorMapper.isNetworkError(e)) {
          rethrow;
        }
      }
      await _sleep(
        Duration(seconds: 1 << attempt, milliseconds: _random.nextInt(1000)),
      );
    }
  }

  static final _random = Random();

  static bool _isQuotaError(http.Response res) =>
      res.statusCode == 429 ||
      (res.statusCode == 403 &&
          _quotaReasons.contains(_googleReason(res.body)));

  static bool _isTemporary(http.Response res) =>
      res.statusCode >= 500 || _isQuotaError(res);

  /// Alasan error dari Google, misalnya SERVICE_DISABLED atau
  /// insufficientPermissions. Kosong kalau body tidak bisa dibaca.
  static String _googleReason(String body) {
    try {
      final error = (jsonDecode(body) as Map)['error'] as Map?;
      final details = (error?['details'] as List?) ?? const [];
      for (final d in details) {
        final reason = (d as Map)['reason'];
        if (reason is String && reason.isNotEmpty) return reason;
      }
      final errors = (error?['errors'] as List?) ?? const [];
      if (errors.isNotEmpty) {
        final reason = (errors.first as Map)['reason'];
        if (reason is String && reason.isNotEmpty) return reason;
      }
      final status = error?['status'];
      return status is String ? status : '';
    } catch (_) {
      return '';
    }
  }

  Future<Map<String, dynamic>> _getJson(
    Uri uri,
    String token, {
    required int units,
    bool interactive = false,
  }) async {
    if (token == _staleToken && _freshToken != null) token = _freshToken!;
    var res = await _send(uri, token, units);

    if (res.statusCode == 401) {
      // Token di cache sudah mati (misalnya izin dicabut dari akun Google).
      // Buang dari cache, minta token baru, lalu coba sekali lagi.
      await _google.clearToken(token);
      final fresh = await _google.accessTokenFor(
        const [scope],
        interactive: interactive,
        // Saat baru menghubungkan, pakai akun yang barusan dipilih.
        email: connectedEmail.value ?? _google.account?.email,
      );
      _staleToken = token;
      _freshToken = fresh;
      res = await _send(uri, fresh, units);
    }

    if (res.statusCode == 401) {
      throw const AppException(
        'Akses Gmail kedaluwarsa. Hubungkan ulang Gmail di menu sinkronisasi.',
      );
    }
    if (_isQuotaError(res)) {
      throw const AppException(
        'Kuota Gmail per menit sedang penuh. Tunggu sekitar 1 menit lalu '
        'sinkronkan lagi, email yang sudah terbaca tidak diulang.',
      );
    }
    if (res.statusCode == 403) {
      final reason = _googleReason(res.body);
      throw AppException(
        'Gmail menolak akses${reason.isEmpty ? '' : ' ($reason)'}. '
        'Pastikan Gmail API aktif dan akun ini terdaftar sebagai test user.',
      );
    }
    if (res.statusCode >= 400) {
      throw AppException('Gagal membaca Gmail (kode ${res.statusCode}).');
    }
    return Map<String, dynamic>.from(jsonDecode(res.body) as Map);
  }
}
