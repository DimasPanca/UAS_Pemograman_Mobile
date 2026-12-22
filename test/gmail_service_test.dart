import 'dart:convert';

import 'package:dompet_sync/app/core/utils/app_exception.dart';
import 'package:dompet_sync/app/data/services/gmail_quota.dart';
import 'package:dompet_sync/app/data/services/gmail_service.dart';
import 'package:dompet_sync/app/data/services/google_auth_service.dart';
import 'package:dompet_sync/app/data/services/storage_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'gmail_quota_test.dart' show FakeClock;

class _FakeGoogle extends GoogleAuthService {
  final cleared = <String>[];
  var _serial = 1;

  @override
  Future<String> accessTokenFor(
    List<String> scopes, {
    required bool interactive,
    String? email,
  }) async =>
      'token-$_serial';

  @override
  Future<void> clearToken(String accessToken) async {
    cleared.add(accessToken);
    _serial++;
  }
}

http.Response _googleError(int code, String reason) => http.Response(
      jsonEncode({
        'error': {
          'code': code,
          'details': [
            {'reason': reason},
          ],
        },
      }),
      code,
    );

http.Response _message(String id) => http.Response(
      jsonEncode({
        'id': id,
        'internalDate': '1780000000000',
        'payload': {
          'mimeType': 'text/plain',
          'headers': [
            {'name': 'From', 'value': 'bca@bca.co.id'},
          ],
          'body': {'data': base64Url.encode(utf8.encode('isi $id'))},
        },
      }),
      200,
    );

void main() {
  late FakeClock clock;
  late _FakeGoogle google;
  late List<http.Request> sent;

  GmailService service(http.Response Function(http.Request r, int n) reply) {
    return GmailService(
      client: MockClient((r) async {
        sent.add(r);
        return reply(r, sent.length);
      }),
      quota: GmailQuota(elapsed: clock.elapsed, sleep: clock.sleep),
      sleep: clock.sleep,
    ).init();
  }

  setUp(() async {
    Get.reset();
    SharedPreferences.setMockInitialValues({'gmail_connected_email': 'a@b.c'});
    await Get.putAsync(() => StorageService().init());
    google = _FakeGoogle();
    Get.put<GoogleAuthService>(google);
    clock = FakeClock();
    sent = [];
  });

  test('batas kuota Gmail ditunggu lalu dicoba lagi, bukan langsung gagal',
      () async {
    final gmail = service((r, n) =>
        n <= 2 ? _googleError(403, 'RATE_LIMIT_EXCEEDED') : _message('a'));

    final m = await gmail.getMessage('a', 'token-1');

    expect(m.body, 'isi a');
    expect(sent, hasLength(3));
    expect(clock.sleeps, hasLength(2));
    expect(clock.sleeps[1], greaterThan(clock.sleeps[0]));
  });

  test('menunggu lebih dari satu menit sebelum menyerah karena kuota',
      () async {
    final gmail = service((r, n) => _googleError(403, 'RATE_LIMIT_EXCEEDED'));

    await expectLater(
      gmail.getMessage('a', 'token-1'),
      throwsA(isA<AppException>()
          .having((e) => e.message, 'pesan', contains('Kuota Gmail'))),
    );
    expect(clock.time, greaterThan(const Duration(minutes: 1)));
  });

  test('server Google yang sedang gangguan (503) dicoba lagi', () async {
    final gmail = service(
        (r, n) => n == 1 ? http.Response('', 503) : _message('a'));
    expect((await gmail.getMessage('a', 'token-1')).body, 'isi a');
  });

  test('403 selain kuota langsung dilaporkan beserta alasannya', () async {
    final gmail = service((r, n) => _googleError(403, 'SERVICE_DISABLED'));
    await expectLater(
      gmail.getMessage('a', 'token-1'),
      throwsA(isA<AppException>()
          .having((e) => e.message, 'pesan', contains('SERVICE_DISABLED'))),
    );
    expect(sent, hasLength(1));
  });

  test('tanpa internet dicoba 3 kali saja supaya pengguna tidak lama menunggu',
      () async {
    final gmail = service((r, n) => throw http.ClientException('offline'));
    await expectLater(
      gmail.getMessage('a', 'token-1'),
      throwsA(isA<http.ClientException>()),
    );
    expect(sent, hasLength(3));
    expect(clock.time, lessThan(const Duration(seconds: 10)));
  });

  test('token yang ditolak (401) dibuang lalu diganti token baru', () async {
    final gmail = service((r, n) =>
        r.headers['Authorization'] == 'Bearer token-1'
            ? http.Response('', 401)
            : _message('a'));
    expect((await gmail.getMessage('a', 'token-1')).body, 'isi a');
    expect(google.cleared, ['token-1']);
  });

  test('semua halaman hasil pencarian diambil, email lama tidak terlewat',
      () async {
    final gmail = service((r, n) {
      final page = int.parse(r.url.queryParameters['pageToken'] ?? '0');
      return http.Response(
        jsonEncode({
          'messages': [
            for (var i = 0; i < 100; i++) {'id': 'p$page-$i'},
          ],
          if (page < 2) 'nextPageToken': '${page + 1}',
        }),
        200,
      );
    });
    final ids = await gmail.listMessageIds(
      token: 'token-1',
      after: DateTime(2026, 10, 1),
    );
    expect(ids.toSet(), hasLength(300));
  });

  test('membaca 100 email sekaligus tetap di bawah kuota per menit', () async {
    final gmail = service((r, n) => _message('x'));
    final waits = <Duration>[];
    gmail.onWait = waits.add;
    await Future.wait(
      List.generate(100, (i) => gmail.getMessage('$i', 'token-1')),
    );
    expect(waits, isNotEmpty);
    expect(clock.time, const Duration(minutes: 1));
  });

  test('email yang sudah diproses diingat, dan dilupakan saat putus koneksi',
      () async {
    final gmail = service((r, n) => _message('x'));
    await gmail.markProcessed(['a', 'b']);
    await gmail.markProcessed(['c']);
    final afterRestart = service((r, n) => _message('x'));
    expect(afterRestart.processedIds, {'a', 'b', 'c'});

    await afterRestart.disconnect();
    expect(afterRestart.processedIds, isEmpty);
  });

  test('parser diperbarui: email yang dulu dilewati dibaca ulang', () async {
    final storage = Get.find<StorageService>();
    await storage.setInt('gmail_last_sync_ms', 1);
    await storage.setString('gmail_processed_ids', 'a,b');

    // Versi parser belum pernah dicatat, artinya dari aplikasi versi lama.
    await storage.remove('gmail_parser_version');
    final updated = service((r, n) => _message('a'));
    expect(updated.isConnected, isTrue);
    expect(updated.lastSync.value, isNull);
    expect(updated.processedIds, isEmpty);

    // Dibuka lagi dengan versi yang sama: catatan sinkron tetap dipakai.
    await updated.markProcessed(['c']);
    await updated.markSynced(DateTime(2026, 12), ['c']);
    final reopened = service((r, n) => _message('a'));
    expect(reopened.lastSync.value, DateTime(2026, 12));
    expect(reopened.processedIds, {'c'});
  });
}
