import 'dart:io';

import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/category_model.dart';
import '../models/transaction_model.dart';

/// Membuat file CSV dari daftar transaksi lalu membagikannya.
/// File bisa dibuka di Excel atau Google Sheets.
class CsvExportService {
  static const _header = [
    'Tanggal',
    'Jam',
    'Jenis',
    'Judul',
    'Kategori',
    'Nominal',
    'Metode',
    'Merchant / Tujuan',
    'Sumber',
    'No. Referensi',
    'Catatan',
  ];

  String buildCsv(
    List<TransactionModel> items,
    CategoryModel? Function(String? id) categoryOf,
  ) {
    final date = DateFormat('yyyy-MM-dd');
    final time = DateFormat('HH:mm');
    final buffer = StringBuffer()..writeln(_header.map(_escape).join(','));

    for (final t in items) {
      buffer.writeln([
        date.format(t.occurredAt),
        time.format(t.occurredAt),
        t.isIncome ? 'Pemasukan' : 'Pengeluaran',
        t.title,
        categoryOf(t.categoryId)?.name ?? 'Tanpa kategori',
        t.signedAmount.toStringAsFixed(0),
        TxChannel.label(t.channel),
        t.merchant ?? '',
        t.isFromGmail ? 'Email BCA' : 'Manual',
        t.referenceNo ?? '',
        t.note ?? '',
      ].map(_escape).join(','));
    }
    return buffer.toString();
  }

  Future<File> writeFile(String csv) async {
    final dir = await getTemporaryDirectory();
    final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
    final file = File(p.join(dir.path, 'dompetsync_$stamp.csv'));
    // BOM agar Excel membaca UTF-8 dengan benar.
    await file.writeAsString('﻿$csv');
    return file;
  }

  Future<void> share(File file) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'text/csv')],
        subject: 'Ekspor transaksi DompetSync',
        text: 'Data transaksi dari DompetSync',
      ),
    );
  }

  String _escape(String value) {
    final needsQuote = value.contains(',') ||
        value.contains('"') ||
        value.contains('\n') ||
        value.contains('\r');
    final escaped = value.replaceAll('"', '""');
    return needsQuote ? '"$escaped"' : escaped;
  }
}
