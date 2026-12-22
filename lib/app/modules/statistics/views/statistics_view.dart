import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/charts/category_donut_chart.dart';
import '../../../core/widgets/charts/chart_card.dart';
import '../../../core/widgets/charts/cumulative_line_chart.dart';
import '../../../core/widgets/charts/income_expense_bar_chart.dart';
import '../../../core/widgets/charts/ranking_bars.dart';
import '../../../core/widgets/charts/savings_gauge.dart';
import '../../../core/widgets/charts/spending_heatmap.dart';
import '../../../core/widgets/charts/weekday_radar_chart.dart';
import '../../../core/widgets/state_views.dart';
import '../controllers/statistics_controller.dart';

class StatisticsView extends GetView<StatisticsController> {
  const StatisticsView({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: controller.refreshData,
        child: Obx(() {
          // Membaca period agar seluruh isi ikut berubah saat periode diganti.
          final period = controller.period.value;
          final hasData = controller.hasData;

          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              Text(
                'Statistik',
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final p in StatPeriod.values)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(p.label),
                          selected: period == p,
                          showCheckmark: false,
                          onSelected: (_) => controller.setPeriod(p),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (!hasData)
                const Card(
                  child: EmptyState(
                    icon: Icons.insights_rounded,
                    title: 'Belum ada data',
                    message:
                        'Statistik akan muncul setelah ada transaksi pada periode ini.',
                  ),
                )
              else ..._content(context),
            ],
          );
        }),
      ),
    );
  }

  List<Widget> _content(BuildContext context) {
    final c = controller;
    final slices = c.categorySlices;
    final merchants = c.topMerchants;
    final weekday = c.weekdayTotals;
    final hasWeekday = weekday.any((v) => v > 0);
    final mom = c.monthOverMonth;
    final biggest = c.biggest;

    return [
      _SummaryRow(income: c.income, expense: c.expense),
      const SizedBox(height: 16),
      ChartCard(
        title: 'Kesehatan keuangan',
        subtitle: '${c.rangeLabel}, persentase pemasukan yang tersisa',
        icon: Icons.favorite_rounded,
        child: Row(
          children: [
            SavingsGauge(rate: c.savingsRate),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Insight(
                    icon: Icons.today_rounded,
                    label: 'Rata-rata per hari',
                    value: Fmt.currency(c.averageDaily),
                  ),
                  _Insight(
                    icon: Icons.calendar_view_week_rounded,
                    label: 'Hari paling boros',
                    value: c.busiestWeekday ?? '-',
                  ),
                  _Insight(
                    icon: Icons.trending_up_rounded,
                    label: 'Transaksi terbesar',
                    value: biggest == null ? '-' : Fmt.compact(biggest.amount),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      if (slices.isNotEmpty) ...[
        ChartCard(
          title: 'Pengeluaran per kategori',
          subtitle: '${c.rangeLabel}, ketuk grafik untuk detail',
          icon: Icons.donut_large_rounded,
          child: CategoryDonutChart(slices: slices, maxLegend: 8),
        ),
        const SizedBox(height: 16),
      ],
      ChartCard(
        title: 'Tren pemasukan dan pengeluaran',
        subtitle: '${c.monthlyTrend.length} bulan terakhir',
        icon: Icons.bar_chart_rounded,
        child: IncomeExpenseBarChart(points: c.monthlyTrend),
      ),
      const SizedBox(height: 16),
      ChartCard(
        title: 'Laju pengeluaran',
        subtitle: 'Akumulasi bulan ini dibanding bulan lalu',
        icon: Icons.show_chart_rounded,
        trailing: mom == null ? null : _ChangeBadge(change: mom),
        child: CumulativeLineChart(
          current: c.cumulativeThisMonth,
          previous: c.cumulativeLastMonth,
          todayIndex: c.todayIndex,
        ),
      ),
      const SizedBox(height: 16),
      ChartCard(
        title: 'Kalender pengeluaran',
        subtitle: Fmt.monthYear(c.thisMonth),
        icon: Icons.calendar_month_rounded,
        child: SpendingHeatmap(
          month: c.thisMonth,
          dailyValues: c.heatmapValues,
        ),
      ),
      const SizedBox(height: 16),
      if (hasWeekday) ...[
        ChartCard(
          title: 'Pola mingguan',
          subtitle: 'Total pengeluaran per hari, ${c.rangeLabel.toLowerCase()}',
          icon: Icons.radar_rounded,
          child: WeekdayRadarChart(values: weekday),
        ),
        const SizedBox(height: 16),
      ],
      if (merchants.isNotEmpty) ...[
        ChartCard(
          title: 'Tempat paling sering',
          subtitle: 'Merchant dan tujuan transfer terbesar',
          icon: Icons.storefront_rounded,
          child: TopMerchantsBars(items: merchants),
        ),
        const SizedBox(height: 16),
      ],
      if (c.channelTotals.isNotEmpty)
        ChartCard(
          title: 'Metode pembayaran',
          subtitle: 'Proporsi pengeluaran per metode',
          icon: Icons.payments_rounded,
          child: ChannelSplitBar(totals: c.channelTotals),
        ),
    ];
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.income, required this.expense});

  final double income;
  final double expense;

  @override
  Widget build(BuildContext context) {
    final net = income - expense;
    return Row(
      children: [
        Expanded(
          child: _SummaryTile(
            label: 'Masuk',
            value: income,
            gradient: AppColors.incomeGradient,
            icon: Icons.south_west_rounded,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _SummaryTile(
            label: 'Keluar',
            value: expense,
            gradient: AppColors.expenseGradient,
            icon: Icons.north_east_rounded,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _SummaryTile(
            label: 'Selisih',
            value: net,
            gradient: AppColors.heroGradient,
            icon: Icons.account_balance_wallet_rounded,
          ),
        ),
      ],
    );
  }
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile({
    required this.label,
    required this.value,
    required this.gradient,
    required this.icon,
  });

  final String label;
  final double value;
  final Gradient gradient;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Colors.white, size: 18),
          const SizedBox(height: 10),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: 12,
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              Fmt.compact(value),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 17,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Insight extends StatelessWidget {
  const _Insight({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Theme.of(context).hintColor),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    color: Theme.of(context).hintColor,
                  ),
                ),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ChangeBadge extends StatelessWidget {
  const _ChangeBadge({required this.change});

  final double change;

  @override
  Widget build(BuildContext context) {
    final up = change > 0;
    final color = up ? AppColors.expense : AppColors.income;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            up ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
            size: 14,
            color: color,
          ),
          const SizedBox(width: 2),
          Text(
            '${(change.abs() * 100).round()}%',
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
