import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../models/category_model.dart';
import '../models/transaction_model.dart';

class CategorySlice {
  const CategorySlice({
    required this.name,
    required this.color,
    required this.icon,
    required this.amount,
    required this.percent,
    required this.count,
    this.categoryId,
  });

  final String? categoryId;
  final String name;
  final Color color;
  final IconData icon;
  final double amount;
  final double percent;
  final int count;
}

class MonthPoint {
  const MonthPoint(this.month, this.income, this.expense);

  final DateTime month;
  final double income;
  final double expense;

  double get net => income - expense;
}

class MerchantStat {
  const MerchantStat(this.name, this.amount, this.count);

  final String name;
  final double amount;
  final int count;
}

class BudgetStatus {
  const BudgetStatus(this.category, this.spent);

  final CategoryModel category;
  final double spent;

  double get limit => category.monthlyLimit ?? 0;
  double get ratio => limit <= 0 ? 0 : spent / limit;
  double get remaining => limit - spent;
  bool get isOver => ratio >= 1;
  bool get isWarning => ratio >= 0.8 && ratio < 1;
}

/// Perhitungan statistik keuangan. Murni Dart sehingga mudah diuji.
class FinanceAnalytics {
  FinanceAnalytics(this.transactions, this.categoryOf);

  final List<TransactionModel> transactions;
  final CategoryModel? Function(String? id) categoryOf;

  static DateTime monthStart(DateTime d) => DateTime(d.year, d.month);
  static DateTime monthEnd(DateTime d) => DateTime(d.year, d.month + 1);

  List<TransactionModel> between(DateTime from, DateTime to) => transactions
      .where((t) => !t.occurredAt.isBefore(from) && t.occurredAt.isBefore(to))
      .toList();

  List<TransactionModel> _expenses(DateTime from, DateTime to) =>
      between(from, to).where((t) => !t.isIncome).toList();

  double totalIncome(DateTime from, DateTime to) => between(from, to)
      .where((t) => t.isIncome)
      .fold(0.0, (s, t) => s + t.amount);

  double totalExpense(DateTime from, DateTime to) =>
      _expenses(from, to).fold(0.0, (s, t) => s + t.amount);

  /// Persentase uang yang tersisa dari pemasukan (0..1). Null jika tidak ada pemasukan.
  double? savingsRate(DateTime from, DateTime to) {
    final income = totalIncome(from, to);
    if (income <= 0) return null;
    return ((income - totalExpense(from, to)) / income)
        .clamp(-1.0, 1.0)
        .toDouble();
  }

  List<CategorySlice> expenseByCategory(DateTime from, DateTime to) {
    final totals = <String?, double>{};
    final counts = <String?, int>{};
    for (final t in _expenses(from, to)) {
      totals[t.categoryId] = (totals[t.categoryId] ?? 0) + t.amount;
      counts[t.categoryId] = (counts[t.categoryId] ?? 0) + 1;
    }
    final sum = totals.values.fold(0.0, (s, v) => s + v);
    if (sum <= 0) return [];

    final slices = totals.entries.map((e) {
      final c = categoryOf(e.key);
      return CategorySlice(
        categoryId: e.key,
        name: c?.name ?? 'Tanpa kategori',
        color: c?.colorValue ?? AppColors.textMuted,
        icon: c?.iconData ?? Icons.help_outline_rounded,
        amount: e.value,
        percent: e.value / sum,
        count: counts[e.key] ?? 0,
      );
    }).toList()
      ..sort((a, b) => b.amount.compareTo(a.amount));
    return slices;
  }

  /// Pemasukan dan pengeluaran per bulan, [count] bulan terakhir sampai [endMonth].
  List<MonthPoint> monthly(DateTime endMonth, int count) {
    return List.generate(count, (i) {
      final m = DateTime(endMonth.year, endMonth.month - (count - 1 - i));
      final from = monthStart(m);
      final to = monthEnd(m);
      return MonthPoint(m, totalIncome(from, to), totalExpense(from, to));
    });
  }

  /// Pengeluaran per tanggal dalam satu bulan (indeks 0 = tanggal 1).
  List<double> dailyExpense(DateTime month) {
    final days = DateUtils.getDaysInMonth(month.year, month.month);
    final values = List<double>.filled(days, 0);
    for (final t in _expenses(monthStart(month), monthEnd(month))) {
      values[t.occurredAt.day - 1] += t.amount;
    }
    return values;
  }

  /// Akumulasi pengeluaran harian dalam satu bulan.
  List<double> cumulativeExpense(DateTime month) {
    var running = 0.0;
    return dailyExpense(month).map((v) => running += v).toList();
  }

  /// Pengeluaran [days] hari terakhir sampai hari ini.
  List<double> lastDaysExpense(int days, {DateTime? now}) {
    final today = DateUtils.dateOnly(now ?? DateTime.now());
    final start = today.subtract(Duration(days: days - 1));
    final values = List<double>.filled(days, 0);
    for (final t in _expenses(start, today.add(const Duration(days: 1)))) {
      final index = DateUtils.dateOnly(t.occurredAt).difference(start).inDays;
      if (index >= 0 && index < days) values[index] += t.amount;
    }
    return values;
  }

  /// Total pengeluaran per hari dalam seminggu (indeks 0 = Senin).
  List<double> weekdayTotals(DateTime from, DateTime to) {
    final values = List<double>.filled(7, 0);
    for (final t in _expenses(from, to)) {
      values[t.occurredAt.weekday - 1] += t.amount;
    }
    return values;
  }

  List<MerchantStat> topMerchants(DateTime from, DateTime to, {int limit = 5}) {
    final totals = <String, double>{};
    final counts = <String, int>{};
    for (final t in _expenses(from, to)) {
      final name = (t.merchant ?? t.title).trim();
      if (name.isEmpty) continue;
      final key = name.toUpperCase();
      totals[key] = (totals[key] ?? 0) + t.amount;
      counts[key] = (counts[key] ?? 0) + 1;
    }
    final list = totals.entries
        .map((e) => MerchantStat(e.key, e.value, counts[e.key] ?? 0))
        .toList()
      ..sort((a, b) => b.amount.compareTo(a.amount));
    return list.take(limit).toList();
  }

  /// Total pengeluaran per metode pembayaran.
  Map<String, double> channelTotals(DateTime from, DateTime to) {
    final result = <String, double>{};
    for (final t in _expenses(from, to)) {
      result[t.channel] = (result[t.channel] ?? 0) + t.amount;
    }
    return result;
  }

  TransactionModel? biggestExpense(DateTime from, DateTime to) {
    TransactionModel? best;
    for (final t in _expenses(from, to)) {
      if (best == null || t.amount > best.amount) best = t;
    }
    return best;
  }

  /// Rata-rata pengeluaran per hari dari [from] sampai hari ini (atau [to]).
  double averageDailyExpense(DateTime from, DateTime to) {
    final now = DateTime.now();
    final end = to.isAfter(now) ? now : to;
    final days = end.difference(from).inDays + 1;
    if (days <= 0) return 0;
    return totalExpense(from, to) / days;
  }

  List<BudgetStatus> budgets(List<CategoryModel> categories, DateTime month) {
    final from = monthStart(month);
    final to = monthEnd(month);
    final list = categories
        .where((c) => !c.isIncome && c.hasLimit)
        .map((c) => BudgetStatus(
              c,
              _expenses(from, to)
                  .where((t) => t.categoryId == c.id)
                  .fold(0.0, (s, t) => s + t.amount),
            ))
        .toList()
      ..sort((a, b) => b.ratio.compareTo(a.ratio));
    return list;
  }
}
