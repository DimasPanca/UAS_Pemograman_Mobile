import 'package:dompet_sync/app/data/models/category_model.dart';
import 'package:dompet_sync/app/data/models/transaction_model.dart';
import 'package:dompet_sync/app/data/services/csv_export_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final sample = TransactionModel(
    id: 'tx-1',
    userId: 'user-1',
    categoryId: 'cat-1',
    type: 'expense',
    amount: 65000,
    title: 'Makan siang, warteg',
    merchant: 'Warteg Bahari',
    channel: TxChannel.qris,
    occurredAt: DateTime(2026, 12, 1, 12, 30),
  );

  group('TransactionModel', () {
    test('toLocalMap lalu fromMap menghasilkan data yang sama', () {
      final copy = TransactionModel.fromMap(sample.toLocalMap());
      expect(copy.id, sample.id);
      expect(copy.amount, 65000);
      expect(copy.channel, TxChannel.qris);
      expect(copy.occurredAt, sample.occurredAt);
      expect(copy.isSynced, isTrue);
    });

    test('toRemoteMap tidak mengirim sync_status', () {
      expect(sample.toRemoteMap().containsKey('sync_status'), isFalse);
    });

    test('signedAmount negatif untuk pengeluaran', () {
      expect(sample.signedAmount, -65000);
      expect(sample.copyWith(type: 'income').signedAmount, 65000);
    });

    test('amount dari Supabase bisa berupa int atau string', () {
      final map = sample.toRemoteMap()..['amount'] = '20000.00';
      expect(TransactionModel.fromMap(map).amount, 20000);
    });
  });

  group('CsvExportService', () {
    test('membuat header dan meng-escape koma', () {
      const category = CategoryModel(
        id: 'cat-1',
        userId: 'user-1',
        name: 'Makan & Minum',
        type: 'expense',
        icon: 'restaurant',
        color: '#F97316',
      );
      final csv = CsvExportService().buildCsv(
        [sample],
        (id) => id == 'cat-1' ? category : null,
      );
      final lines = csv.trim().split('\n');
      expect(lines.first, startsWith('Tanggal,Jam,Jenis'));
      expect(lines[1], contains('"Makan siang, warteg"'));
      expect(lines[1], contains('-65000'));
      expect(lines[1], contains('QRIS'));
    });
  });
}
