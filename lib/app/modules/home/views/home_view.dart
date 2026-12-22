import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/charts/budget_progress_list.dart';
import '../../../core/widgets/charts/category_donut_chart.dart';
import '../../../core/widgets/charts/chart_card.dart';
import '../../../core/widgets/charts/sparkline.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/transaction_tile.dart';
import '../../../core/widgets/user_avatar.dart';
import '../controllers/home_controller.dart';

class HomeView extends GetView<HomeController> {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: controller.refreshData,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
          children: [
            Obx(
              () => _Header(
                greeting: controller.greeting,
                name: controller.displayName,
                avatarUrl: controller.avatarUrl,
              ),
            ),
            const SizedBox(height: 16),
            Obx(
              () => controller.sync.isOffline.value
                  ? const _OfflineBanner()
                  : const SizedBox.shrink(),
            ),
            Obx(
              () => _BalanceCard(
                balance: controller.balance,
                income: controller.income,
                expense: controller.expense,
                sparkline: controller.last14Days,
              ),
            ),
            const SizedBox(height: 16),
            Obx(
              () => _GmailStatusCard(
                connected: controller.gmail.isConnected,
                email: controller.gmail.connectedEmail.value,
                lastSync: controller.gmail.lastSync.value,
                running: controller.importer.isRunning.value,
                countThisMonth: controller.gmailCountThisMonth,
                onTap: controller.openGmailSync,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _QuickAction(
                  icon: Icons.south_west_rounded,
                  label: 'Masuk',
                  color: AppColors.income,
                  onTap: controller.addIncome,
                ),
                _QuickAction(
                  icon: Icons.north_east_rounded,
                  label: 'Keluar',
                  color: AppColors.expense,
                  onTap: controller.addExpense,
                ),
                _QuickAction(
                  icon: Icons.insights_rounded,
                  label: 'Statistik',
                  color: AppColors.secondary,
                  onTap: controller.openStatistics,
                ),
                _QuickAction(
                  icon: Icons.savings_rounded,
                  label: 'Anggaran',
                  color: AppColors.violet,
                  onTap: controller.openCategories,
                ),
              ],
            ),
            const SizedBox(height: 20),
            Obx(() {
              final slices = controller.categorySlices;
              if (slices.isEmpty) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: ChartCard(
                  title: 'Pengeluaran bulan ini',
                  subtitle:
                      'Rata-rata ${Fmt.currency(controller.averageDaily)} per hari',
                  icon: Icons.donut_large_rounded,
                  trailing: TextButton(
                    onPressed: controller.openStatistics,
                    child: const Text('Detail'),
                  ),
                  child: CategoryDonutChart(slices: slices, maxLegend: 4),
                ),
              );
            }),
            Obx(() {
              final budgets = controller.budgets;
              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: ChartCard(
                  title: 'Anggaran bulan ini',
                  subtitle: budgets.isEmpty
                      ? 'Belum ada batas pengeluaran'
                      : '${budgets.where((b) => b.isOver).length} kategori melewati batas',
                  icon: Icons.savings_rounded,
                  child: budgets.isEmpty
                      ? _BudgetCta(onTap: controller.openCategories)
                      : BudgetProgressList(
                          items: budgets.take(4).toList(),
                          onTap: controller.openCategories,
                        ),
                ),
              );
            }),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Transaksi terbaru',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                TextButton(
                  onPressed: controller.seeAll,
                  child: const Text('Lihat semua'),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Obx(() {
              final items = controller.recent;
              if (items.isEmpty) {
                return Card(
                  child: EmptyState(
                    compact: true,
                    icon: Icons.receipt_long_rounded,
                    title: 'Belum ada transaksi',
                    message:
                        'Hubungkan Gmail atau catat transaksi pertamamu secara manual.',
                    actionLabel: 'Catat sekarang',
                    onAction: controller.addExpense,
                  ),
                );
              }
              return Card(
                child: Column(
                  children: [
                    for (final t in items)
                      TransactionTile(
                        transaction: t,
                        category: controller.categoryOf(t.categoryId),
                        showDate: true,
                        onTap: () => controller.openDetail(t),
                      ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.greeting,
    required this.name,
    this.avatarUrl,
  });

  final String greeting;
  final String name;
  final String? avatarUrl;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                greeting,
                style: TextStyle(color: Theme.of(context).hintColor),
              ),
              const SizedBox(height: 2),
              Text(
                name,
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
            ],
          ),
        ),
        UserAvatar(name: name, imageUrl: avatarUrl),
      ],
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({
    required this.balance,
    required this.income,
    required this.expense,
    required this.sparkline,
  });

  final double balance;
  final double income;
  final double expense;
  final List<double> sparkline;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
      decoration: BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.30),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Sisa uang ${Fmt.monthYear(DateTime.now())}',
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.85)),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  '14 hari',
                  style: TextStyle(color: Colors.white, fontSize: 11),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              Fmt.currency(balance),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 32,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Sparkline(values: sparkline, height: 52),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _Flow(
                  label: 'Pemasukan',
                  value: income,
                  icon: Icons.south_west_rounded,
                ),
              ),
              Container(
                width: 1,
                height: 36,
                color: Colors.white.withValues(alpha: 0.25),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _Flow(
                  label: 'Pengeluaran',
                  value: expense,
                  icon: Icons.north_east_rounded,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Flow extends StatelessWidget {
  const _Flow({required this.label, required this.value, required this.icon});

  final String label;
  final double value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        CircleAvatar(
          radius: 15,
          backgroundColor: Colors.white.withValues(alpha: 0.2),
          child: Icon(icon, size: 16, color: Colors.white),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.8),
                  fontSize: 12,
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  Fmt.currency(value),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _GmailStatusCard extends StatelessWidget {
  const _GmailStatusCard({
    required this.connected,
    required this.email,
    required this.lastSync,
    required this.running,
    required this.countThisMonth,
    required this.onTap,
  });

  final bool connected;
  final String? email;
  final DateTime? lastSync;
  final bool running;
  final int countThisMonth;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = connected ? AppColors.income : AppColors.primary;
    final title = connected
        ? (running ? 'Membaca email BCA...' : 'Impor otomatis aktif')
        : 'Catat otomatis dari email BCA';
    final subtitle = connected
        ? '$countThisMonth transaksi bulan ini dari email. '
            '${lastSync == null ? '' : 'Sinkron ${Fmt.time(lastSync!)}'}'
        : 'Hubungkan Gmail agar transfer dan QRIS tercatat sendiri.';

    return Material(
      color: Theme.of(context).cardColor,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: running
                    ? Padding(
                        padding: const EdgeInsets.all(13),
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: color,
                        ),
                      )
                    : Icon(
                        connected
                            ? Icons.mark_email_read_rounded
                            : Icons.forward_to_inbox_rounded,
                        color: color,
                      ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Theme.of(context).hintColor,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                connected ? Icons.chevron_right_rounded : Icons.link_rounded,
                color: Theme.of(context).hintColor,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(icon, color: color),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BudgetCta extends StatelessWidget {
  const _BudgetCta({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            'Pasang batas belanja per kategori supaya kamu dapat peringatan sebelum kebablasan.',
            style: TextStyle(
              fontSize: 13,
              color: Theme.of(context).hintColor,
              height: 1.4,
            ),
          ),
        ),
        const SizedBox(width: 12),
        FilledButton.tonal(
          onPressed: onTap,
          style: FilledButton.styleFrom(minimumSize: const Size(0, 42)),
          child: const Text('Atur'),
        ),
      ],
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Row(
        children: [
          Icon(Icons.wifi_off_rounded, color: AppColors.warning, size: 20),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Mode offline. Data diambil dari perangkat dan akan disinkronkan saat online.',
              style: TextStyle(fontSize: 12.5),
            ),
          ),
        ],
      ),
    );
  }
}
