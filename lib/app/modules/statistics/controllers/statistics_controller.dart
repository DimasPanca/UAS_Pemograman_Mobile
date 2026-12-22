import 'package:get/get.dart';

import '../../../data/models/transaction_model.dart';
import '../../../data/repositories/category_repository.dart';
import '../../../data/repositories/transaction_repository.dart';
import '../../../data/services/finance_analytics.dart';
import '../../../data/services/sync_service.dart';

enum StatPeriod { thisMonth, threeMonths, sixMonths, oneYear }

extension StatPeriodX on StatPeriod {
  String get label {
    switch (this) {
      case StatPeriod.thisMonth:
        return 'Bulan ini';
      case StatPeriod.threeMonths:
        return '3 bulan';
      case StatPeriod.sixMonths:
        return '6 bulan';
      case StatPeriod.oneYear:
        return '1 tahun';
    }
  }

  int get months {
    switch (this) {
      case StatPeriod.thisMonth:
        return 1;
      case StatPeriod.threeMonths:
        return 3;
      case StatPeriod.sixMonths:
        return 6;
      case StatPeriod.oneYear:
        return 12;
    }
  }
}

/// Semua angka untuk halaman statistik, dihitung dari FinanceAnalytics.
class StatisticsController extends GetxController {
  final _txRepo = Get.find<TransactionRepository>();
  final _catRepo = Get.find<CategoryRepository>();
  final _sync = Get.find<SyncService>();

  final period = StatPeriod.thisMonth.obs;

  FinanceAnalytics get analytics =>
      FinanceAnalytics(_txRepo.transactions, _catRepo.byId);

  DateTime get now => DateTime.now();
  DateTime get thisMonth => DateTime(now.year, now.month);

  DateTime get from =>
      DateTime(now.year, now.month - (period.value.months - 1));
  DateTime get to => DateTime(now.year, now.month + 1);

  String get rangeLabel => period.value == StatPeriod.thisMonth
      ? 'Bulan ini'
      : '${period.value.months} bulan terakhir';

  bool get hasData => analytics.between(from, to).isNotEmpty;

  double get income => analytics.totalIncome(from, to);
  double get expense => analytics.totalExpense(from, to);
  double? get savingsRate => analytics.savingsRate(from, to);
  double get averageDaily => analytics.averageDailyExpense(from, to);

  List<CategorySlice> get categorySlices =>
      analytics.expenseByCategory(from, to);

  /// Minimal 6 bulan agar tren terlihat.
  List<MonthPoint> get monthlyTrend {
    final count = period.value.months < 6 ? 6 : period.value.months;
    return analytics.monthly(thisMonth, count);
  }

  List<double> get cumulativeThisMonth =>
      analytics.cumulativeExpense(thisMonth);

  List<double> get cumulativeLastMonth =>
      analytics.cumulativeExpense(DateTime(now.year, now.month - 1));

  int get todayIndex => now.day - 1;

  List<double> get heatmapValues => analytics.dailyExpense(thisMonth);

  List<double> get weekdayTotals => analytics.weekdayTotals(from, to);

  List<MerchantStat> get topMerchants => analytics.topMerchants(from, to);

  Map<String, double> get channelTotals => analytics.channelTotals(from, to);

  TransactionModel? get biggest => analytics.biggestExpense(from, to);

  /// Hari dengan total pengeluaran terbesar (Senin..Minggu).
  String? get busiestWeekday {
    const names = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
    final totals = weekdayTotals;
    var best = -1;
    var bestValue = 0.0;
    for (var i = 0; i < totals.length; i++) {
      if (totals[i] > bestValue) {
        best = i;
        bestValue = totals[i];
      }
    }
    return best < 0 ? null : names[best];
  }

  /// Perubahan pengeluaran bulan ini dibanding bulan lalu pada tanggal yang sama.
  double? get monthOverMonth {
    final current = cumulativeThisMonth;
    final previous = cumulativeLastMonth;
    if (current.isEmpty || previous.isEmpty) return null;
    final idx = todayIndex.clamp(0, previous.length - 1).toInt();
    final prev = previous[idx];
    if (prev <= 0) return null;
    return (current[todayIndex.clamp(0, current.length - 1).toInt()] - prev) /
        prev;
  }

  void setPeriod(StatPeriod value) => period.value = value;

  Future<void> refreshData() => _sync.refreshAll();
}
