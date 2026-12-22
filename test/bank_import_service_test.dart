import 'dart:convert';

import 'package:dompet_sync/app/core/utils/app_exception.dart';
import 'package:dompet_sync/app/data/models/category_model.dart';
import 'package:dompet_sync/app/data/models/transaction_model.dart';
import 'package:dompet_sync/app/data/repositories/category_repository.dart';
import 'package:dompet_sync/app/data/repositories/transaction_repository.dart';
import 'package:dompet_sync/app/data/services/bank_import_service.dart';
import 'package:dompet_sync/app/data/services/gmail_quota.dart';
import 'package:dompet_sync/app/data/services/gmail_service.dart';
import 'package:dompet_sync/app/data/services/google_auth_service.dart';
import 'package:dompet_sync/app/data/services/notification_service.dart';
import 'package:dompet_sync/app/data/services/storage_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'gmail_quota_test.dart' show FakeClock;

class _FakeGoogle extends GoogleAuthService {
  @override
  Future<String> accessTokenFor(
    List<String> scopes, {
    required bool interactive,
    String? email,
  }) async =>
      'token';
}

/// Menyimpan di memori, menggantikan SQLite dan Supabase.
class _FakeTxRepo extends TransactionRepository {
  @override
  Future<bool> importMany(List<TransactionModel> items) async {
    transactions.addAll(items);
    return true;
  }
}

class _FakeCatRepo extends CategoryRepository {
  var serverUp = true;

  @override
  Future<void> refreshRemote() async {
    if (!serverUp) throw const AppException('server mati');
    categories.assignAll([
      for (final name in ['Belanja Harian', 'Lainnya'])
        CategoryModel(
          id: name,
          userId: 'u',
          name: name,
          type: 'expense',
          icon: 'category',
          color: '#6366F1',
        ),
    ]);
  }
}

class _FakeNotifications extends NotificationService {
  @override
  Future<void> showImportResult(int count, double total) async {}
}

/// Kotak masuk palsu berisi [total] email QRIS.
class _Inbox {
  _Inbox(this.total);

  final int total;
  final read = <String>[];

  /// Kuota habis setelah sekian email terbaca. Null berarti tidak pernah.
  int? quotaAfter;
  void Function(int count)? onRead;

  http.Response call(http.Request r) {
    if (r.url.path.endsWith('/messages')) {
      return http.Response(
        jsonEncode({
          'messages': [
            for (var i = 0; i < total; i++) {'id': 'm$i'},
          ],
        }),
        200,
      );
    }
    if (quotaAfter != null && read.length >= quotaAfter!) {
      return http.Response(
        jsonEncode({
          'error': {
            'details': [
              {'reason': 'RATE_LIMIT_EXCEEDED'},
            ],
          },
        }),
        403,
      );
    }
    final id = r.url.pathSegments.last;
    read.add(id);
    onRead?.call(read.length);
    final body = 'Status : Successful\n'
        'Transaction Date : 03 Dec 2026 17:01:33\n'
        'Transaction Type : QRIS Payment\n'
        'Payment to : IDM INDOMARET\n'
        'Total Payment : IDR 1,000.00\n'
        'Reference No. : ref-$id\n';
    return http.Response(
      jsonEncode({
        'internalDate': '1780000000000',
        'payload': {
          'mimeType': 'text/plain',
          'body': {'data': base64Url.encode(utf8.encode(body))},
        },
      }),
      200,
    );
  }
}

void main() {
  late _Inbox inbox;
  late _FakeTxRepo txRepo;
  late _FakeCatRepo catRepo;
  late BankImportService importer;

  setUp(() async {
    Get.reset();
    SharedPreferences.setMockInitialValues({'gmail_connected_email': 'a@b.c'});
    final clock = FakeClock();
    inbox = _Inbox(20);
    await Get.putAsync(() => StorageService().init());
    Get.put<GoogleAuthService>(_FakeGoogle());
    Get.put<NotificationService>(_FakeNotifications());
    txRepo = _FakeTxRepo();
    Get.put<TransactionRepository>(txRepo);
    catRepo = _FakeCatRepo();
    Get.put<CategoryRepository>(catRepo);
    await catRepo.refreshRemote();
    Get.put(
      GmailService(
        client: MockClient((r) async => inbox.call(r)),
        quota: GmailQuota(elapsed: clock.elapsed, sleep: clock.sleep),
        sleep: clock.sleep,
      ).init(),
    );
    importer = BankImportService();
  });

  test('gagal di tengah jalan: yang terbaca tersimpan, sisanya dilanjutkan',
      () async {
    inbox.quotaAfter = 10;
    await expectLater(
      importer.run(interactive: false),
      throwsA(isA<AppException>()),
    );
    expect(txRepo.transactions, hasLength(10));

    inbox.quotaAfter = null;
    final firstRun = inbox.read.toSet();
    inbox.read.clear();
    final result = await importer.run(interactive: false);

    expect(inbox.read.toSet().intersection(firstRun), isEmpty);
    expect(result.imported, hasLength(10));
    expect(txRepo.referenceNumbers(), hasLength(20));
    expect(txRepo.transactions, hasLength(20));
  });

  test('dipanggil saat impor lain berjalan: ikut menunggu hasil yang sama',
      () async {
    final auto = importer.run(interactive: false);
    final manual = importer.run(interactive: true);
    expect((await manual).imported, hasLength(20));
    expect((await auto).imported, hasLength(20));
    expect(inbox.read, hasLength(20));
  });

  test('transaksi impor yang dihapus pengguna tidak muncul lagi', () async {
    await importer.run(interactive: false);
    txRepo.transactions.removeWhere((t) => t.referenceNo == 'ref-m3');

    final result = await importer.run(interactive: false);

    expect(result.imported, isEmpty);
    expect(txRepo.transactions, hasLength(19));
  });

  test('keluar akun di tengah impor: impor berhenti tanpa sisa catatan',
      () async {
    final gmail = Get.find<GmailService>();
    inbox.onRead = (count) {
      if (count == 7) gmail.disconnect();
    };
    await expectLater(
      importer.run(interactive: false),
      throwsA(isA<AppException>()),
    );
    expect(txRepo.transactions, hasLength(5));
    expect(gmail.processedIds, isEmpty);
    expect(gmail.lastSync.value, isNull);
  });

  test('kategori dimuat dulu supaya hasil impor langsung terkategori',
      () async {
    catRepo.categories.clear();
    await importer.run(interactive: false);
    expect(txRepo.transactions.first.categoryId, 'Belanja Harian');
  });

  test('kategori gagal dimuat: impor berhenti, tidak ada yang tanpa kategori',
      () async {
    catRepo.categories.clear();
    catRepo.serverUp = false;
    await expectLater(
      importer.run(interactive: false),
      throwsA(isA<AppException>()),
    );
    expect(txRepo.transactions, isEmpty);
    expect(Get.find<GmailService>().lastSync.value, isNull);
  });
}
