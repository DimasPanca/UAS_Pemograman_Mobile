import 'package:dompet_sync/app/data/models/category_model.dart';
import 'package:dompet_sync/app/data/models/parsed_bank_transaction.dart';
import 'package:dompet_sync/app/data/models/transaction_model.dart';
import 'package:dompet_sync/app/data/services/auto_categorizer.dart';
import 'package:dompet_sync/app/data/services/finance_analytics.dart';
import 'package:flutter_test/flutter_test.dart';

CategoryModel _cat(String id, String name, {double? limit}) => CategoryModel(
      id: id,
      userId: 'u',
      name: name,
      type: 'expense',
      icon: 'category',
      color: '#6366F1',
      monthlyLimit: limit,
    );

TransactionModel _tx(
  String id,
  double amount,
  DateTime at, {
  String type = 'expense',
  String? categoryId,
  String? merchant,
  String channel = TxChannel.manual,
}) =>
    TransactionModel(
      id: id,
      userId: 'u',
      type: type,
      amount: amount,
      title: merchant ?? 'Transaksi',
      occurredAt: at,
      categoryId: categoryId,
      merchant: merchant,
      channel: channel,
    );

void main() {
  final food = _cat('food', 'Makan & Minum', limit: 100000);
  final shop = _cat('shop', 'Belanja Harian');
  final cats = {food.id: food, shop.id: shop};

  final txs = [
    _tx('1', 50000, DateTime(2026, 12, 1, 12), categoryId: 'food', merchant: 'WARTEG'),
    _tx('2', 40000, DateTime(2026, 12, 2, 19), categoryId: 'food', merchant: 'WARTEG'),
    _tx('3', 30000, DateTime(2026, 12, 2, 8), categoryId: 'shop',
        merchant: 'INDOMARET', channel: TxChannel.qris),
    _tx('4', 2000000, DateTime(2026, 12, 1, 9), type: 'income'),
    _tx('5', 70000, DateTime(2026, 11, 20), categoryId: 'shop'),
  ];

  final analytics = FinanceAnalytics(txs, (id) => cats[id]);
  final from = DateTime(2026, 12);
  final to = DateTime(2027, 1);

  test('total pemasukan dan pengeluaran per periode', () {
    expect(analytics.totalIncome(from, to), 2000000);
    expect(analytics.totalExpense(from, to), 120000);
    expect(analytics.savingsRate(from, to), closeTo(0.94, 0.001));
  });

  test('pengeluaran per kategori diurutkan dari terbesar', () {
    final slices = analytics.expenseByCategory(from, to);
    expect(slices.first.name, 'Makan & Minum');
    expect(slices.first.amount, 90000);
    expect(slices.first.percent, closeTo(0.75, 0.001));
  });

  test('data bulanan dan harian', () {
    final months = analytics.monthly(DateTime(2026, 12), 2);
    expect(months.first.expense, 70000);
    expect(months.last.expense, 120000);

    final daily = analytics.dailyExpense(DateTime(2026, 12));
    expect(daily.length, 31);
    expect(daily[1], 70000);
    expect(analytics.cumulativeExpense(DateTime(2026, 12))[1], 120000);
  });

  test('merchant teratas dan metode pembayaran', () {
    final top = analytics.topMerchants(from, to);
    expect(top.first.name, 'WARTEG');
    expect(top.first.count, 2);
    expect(analytics.channelTotals(from, to)[TxChannel.qris], 30000);
  });

  test('status anggaran', () {
    final budgets = analytics.budgets([food, shop], DateTime(2026, 12));
    expect(budgets.length, 1);
    expect(budgets.first.ratio, closeTo(0.9, 0.001));
    expect(budgets.first.isWarning, isTrue);
  });

  group('AutoCategorizer', () {
    final categorizer = AutoCategorizer();

    ParsedBankTransaction parsed(String merchant, String channel) =>
        ParsedBankTransaction(
          referenceNo: 'r',
          occurredAt: DateTime(2026, 12, 1),
          amount: 1000,
          channel: channel,
          title: merchant,
          rawType: '',
          merchant: merchant,
        );

    test('mengenali merchant umum', () {
      expect(categorizer.suggestName(parsed('IDM INDOMARET D', 'qris')),
          'Belanja Harian');
      expect(categorizer.suggestName(parsed('DANA', 'virtual_account')),
          'Top-up E-Wallet');
      expect(categorizer.suggestName(parsed('BUDI', 'transfer')),
          'Transfer Keluar');
      expect(categorizer.suggestName(parsed('TOKO ABC', 'qris')), 'Lainnya');
    });

    test('tidak salah mencocokkan potongan kata', () {
      // "MIE" tidak boleh cocok dengan "PREMIER".
      expect(categorizer.suggestName(parsed('PREMIER STORE', 'qris')),
          'Lainnya');
    });
  });
}
