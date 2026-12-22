import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/state_views.dart';
import '../../../data/models/transaction_model.dart';
import '../controllers/transaction_detail_controller.dart';

class TransactionDetailView extends GetView<TransactionDetailController> {
  const TransactionDetailView({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final t = controller.transaction;
      if (t == null) {
        return Scaffold(
          appBar: AppBar(),
          body: const Center(
            child: EmptyState(
              icon: Icons.search_off_rounded,
              title: 'Transaksi tidak ditemukan',
              message: 'Mungkin sudah dihapus.',
            ),
          ),
        );
      }

      final category = controller.categoryOf(t.categoryId);
      final color = category?.colorValue ?? AppColors.textMuted;
      final gradient =
          t.isIncome ? AppColors.incomeGradient : AppColors.expenseGradient;

      return Scaffold(
        appBar: AppBar(
          title: const Text('Detail transaksi'),
          actions: [
            IconButton(
              tooltip: 'Ubah',
              onPressed: controller.edit,
              icon: const Icon(Icons.edit_rounded),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: gradient,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Icon(
                      category?.iconData ?? Icons.help_outline_rounded,
                      color: Colors.white,
                      size: 32,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    t.title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    Fmt.signedCurrency(t.amount, isIncome: t.isIncome),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      t.isIncome ? 'Pemasukan' : 'Pengeluaran',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  children: [
                    _InfoRow(
                      icon: Icons.event_rounded,
                      label: 'Waktu',
                      value: Fmt.dateTime(t.occurredAt),
                    ),
                    _InfoRow(
                      icon: category?.iconData ?? Icons.category_rounded,
                      iconColor: color,
                      label: 'Kategori',
                      value: category?.name ?? 'Tanpa kategori',
                    ),
                    _InfoRow(
                      icon: TxChannel.icon(t.channel),
                      label: 'Metode',
                      value: TxChannel.label(t.channel),
                    ),
                    if (t.merchant != null)
                      _InfoRow(
                        icon: Icons.storefront_rounded,
                        label: 'Merchant / tujuan',
                        value: t.merchant!,
                      ),
                    _InfoRow(
                      icon: t.isFromGmail
                          ? Icons.mark_email_read_rounded
                          : Icons.edit_note_rounded,
                      label: 'Sumber',
                      value: t.isFromGmail ? 'Email notifikasi BCA' : 'Input manual',
                    ),
                    if (t.referenceNo != null)
                      _InfoRow(
                        icon: Icons.tag_rounded,
                        label: 'No. referensi',
                        value: t.referenceNo!,
                      ),
                    if (t.note != null)
                      _InfoRow(
                        icon: Icons.notes_rounded,
                        label: 'Catatan',
                        value: t.note!,
                      ),
                    _InfoRow(
                      icon: t.isSynced
                          ? Icons.cloud_done_rounded
                          : Icons.cloud_upload_outlined,
                      iconColor: t.isSynced ? AppColors.income : AppColors.warning,
                      label: 'Status',
                      value: t.isSynced
                          ? 'Tersinkron ke server'
                          : 'Menunggu sinkron',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: controller.isDeleting.value
                        ? null
                        : controller.confirmDelete,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.expense,
                      side: const BorderSide(color: AppColors.expense),
                    ),
                    icon: const Icon(Icons.delete_outline_rounded),
                    label: const Text('Hapus'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: controller.edit,
                    icon: const Icon(Icons.edit_rounded),
                    label: const Text('Ubah'),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    });
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.iconColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: iconColor ?? Theme.of(context).hintColor),
      title: Text(
        label,
        style: TextStyle(fontSize: 12.5, color: Theme.of(context).hintColor),
      ),
      subtitle: Text(
        value,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: Theme.of(context).textTheme.bodyLarge?.color,
        ),
      ),
    );
  }
}
