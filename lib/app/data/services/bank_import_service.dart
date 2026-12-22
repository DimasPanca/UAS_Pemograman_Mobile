import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../core/utils/app_exception.dart';
import '../models/transaction_model.dart';
import '../parsers/bca_email_parser.dart';
import '../repositories/category_repository.dart';
import '../repositories/transaction_repository.dart';
import 'auto_categorizer.dart';
import 'gmail_service.dart';
import 'notification_service.dart';

class ImportResult {
  const ImportResult({
    required this.scanned,
    required this.skipped,
    required this.imported,
  });

  /// Jumlah email BCA yang diperiksa.
  final int scanned;

  /// Email yang bukan transaksi, gagal, atau sudah pernah tercatat.
  final int skipped;
  final List<TransactionModel> imported;

  double get total => imported.fold(0.0, (s, t) => s + t.amount);
}

/// Alur impor otomatis:
/// Gmail -> email BCA -> parser -> kategori otomatis -> simpan transaksi.
class BankImportService extends GetxService {
  GmailService get _gmail => Get.find<GmailService>();
  TransactionRepository get _txRepo => Get.find<TransactionRepository>();
  CategoryRepository get _catRepo => Get.find<CategoryRepository>();
  NotificationService get _notifications => Get.find<NotificationService>();

  final _parser = const BcaEmailParser();
  final _categorizer = AutoCategorizer();

  final isRunning = false.obs;
  final progress = 0.0.obs;
  final status = ''.obs;
  final lastResult = Rxn<ImportResult>();

  /// Batas pengambilan email pertama kali.
  static const firstSyncDays = 60;

  Future<ImportResult>? _current;

  /// Menjalankan impor. Jika impor lain sedang berjalan (misalnya impor
  /// otomatis saat aplikasi dibuka), pemanggil ikut menunggu hasil yang sama.
  Future<ImportResult> run({required bool interactive, bool notify = true}) =>
      _current ??= _run(interactive: interactive, notify: notify)
          .whenComplete(() => _current = null);

  Future<ImportResult> _run({
    required bool interactive,
    required bool notify,
  }) async {
    isRunning.value = true;
    progress.value = 0;
    status.value = 'Menghubungi Gmail...';
    _gmail.onWait = (wait) => status.value =
        'Menunggu kuota Gmail ${wait.inSeconds + 1} detik, lanjut otomatis...';

    try {
      // Tanpa kategori, hasil impor tidak bisa dikelompokkan.
      if (_catRepo.byType('expense').isEmpty) await _catRepo.refreshRemote();

      final token = await _gmail.accessToken(interactive: interactive);
      final last = _gmail.lastSync.value;
      final since = last == null
          ? DateTime.now().subtract(const Duration(days: firstSyncDays))
          : last.subtract(const Duration(days: 2));

      status.value = 'Mencari email transaksi BCA...';
      final found = await _gmail.listMessageIds(token: token, after: since);
      final processed = _gmail.processedIds;
      final ids = found.where((id) => !processed.contains(id)).toList();

      final known = _txRepo.referenceNumbers();
      final expenseCategories = _catRepo.byType('expense');
      final imported = <TransactionModel>[];
      var skipped = 0;

      const batchSize = 5;
      for (var i = 0; i < ids.length; i += batchSize) {
        final batch = ids.skip(i).take(batchSize).toList();
        final messages = await Future.wait(
          batch.map((id) => _gmail.getMessage(id, token)),
        );

        if (!_gmail.isConnected) {
          throw const AppException('Impor dihentikan karena Gmail diputus.');
        }

        final fresh = <TransactionModel>[];
        for (final m in messages) {
          final parsed = _parser.parse(
            m.body,
            fallbackDate: m.receivedAt,
            fallbackId: 'gmail-${m.id}',
          );
          if (parsed == null || known.contains(parsed.referenceNo)) {
            skipped++;
            continue;
          }
          known.add(parsed.referenceNo);
          final category = _categorizer.resolve(parsed, expenseCategories);
          fresh.add(
            TransactionModel(
              id: _txRepo.newId(),
              userId: '',
              categoryId: category?.id,
              type: 'expense',
              amount: parsed.amount,
              title: parsed.title,
              merchant: parsed.merchant,
              note: parsed.note,
              channel: parsed.channel,
              source: 'gmail',
              referenceNo: parsed.referenceNo,
              occurredAt: parsed.occurredAt.toLocal(),
            ),
          );
        }

        // Simpan per kelompok supaya impor yang terputus tinggal dilanjutkan.
        await _txRepo.importMany(fresh);
        await _gmail.markProcessed(batch);
        imported.addAll(fresh);

        final done = min(i + batchSize, ids.length);
        progress.value = done / ids.length;
        status.value = 'Membaca email $done dari ${ids.length}...';
      }

      await _gmail.markSynced(DateTime.now(), found);

      final result = ImportResult(
        scanned: ids.length,
        skipped: skipped,
        imported: imported,
      );
      lastResult.value = result;
      progress.value = 1.0;
      status.value = imported.isEmpty
          ? 'Tidak ada transaksi baru.'
          : '${imported.length} transaksi baru tercatat.';

      if (notify && imported.isNotEmpty) {
        await _notifications.showImportResult(imported.length, result.total);
      }
      return result;
    } catch (e) {
      debugPrint('[BankImport] $e');
      status.value = '';
      rethrow;
    } finally {
      isRunning.value = false;
    }
  }

  /// Dijalankan diam-diam saat aplikasi dibuka, jika Gmail sudah terhubung
  /// dan sinkronisasi terakhir lebih dari [minInterval] yang lalu.
  Future<void> autoRun({Duration minInterval = const Duration(minutes: 10)}) async {
    if (!_gmail.isConnected || isRunning.value) return;
    final last = _gmail.lastSync.value;
    if (last != null && DateTime.now().difference(last) < minInterval) return;
    try {
      await run(interactive: false);
    } catch (e) {
      debugPrint('[BankImport] sinkron otomatis dilewati: $e');
    }
  }
}
