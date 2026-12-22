import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/transaction_tile.dart';
import '../controllers/gmail_sync_controller.dart';

class GmailSyncView extends GetView<GmailSyncController> {
  const GmailSyncView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sinkronisasi Gmail')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          const _FlowIllustration(),
          const SizedBox(height: 20),
          Obx(() {
            if (!controller.gmail.isConnected) {
              return _NotConnected(controller: controller);
            }
            return _Connected(controller: controller);
          }),
          const SizedBox(height: 20),
          const _SupportedFormats(),
          const SizedBox(height: 16),
          const _PrivacyNote(),
        ],
      ),
    );
  }
}

class _FlowIllustration extends StatelessWidget {
  const _FlowIllustration();

  @override
  Widget build(BuildContext context) {
    Widget node(IconData icon, String label, Color color) => Column(
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        );

    Widget arrow() => Padding(
          padding: const EdgeInsets.only(bottom: 22),
          child: Icon(
            Icons.arrow_forward_rounded,
            color: Colors.white.withValues(alpha: 0.8),
          ),
        );

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              node(Icons.qr_code_2_rounded, 'Bayar myBCA', AppColors.primary),
              arrow(),
              node(Icons.mail_rounded, 'Email BCA', AppColors.expense),
              arrow(),
              node(Icons.auto_awesome_rounded, 'Tercatat', AppColors.income),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Setiap transaksi myBCA dikirim BCA ke Gmail kamu. DompetSync membaca email itu dan mencatatnya otomatis.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.9),
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _NotConnected extends StatelessWidget {
  const _NotConnected({required this.controller});

  final GmailSyncController controller;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Hubungkan Gmail',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
            ),
            const SizedBox(height: 12),
            const _Step(number: 1, text: 'Pilih akun Gmail yang menerima email notifikasi myBCA.'),
            const _Step(number: 2, text: 'Izinkan akses baca (read-only). Aplikasi tidak bisa mengirim atau menghapus email.'),
            const _Step(number: 3, text: 'Transaksi 60 hari terakhir langsung diimpor, berikutnya otomatis setiap aplikasi dibuka.'),
            const SizedBox(height: 16),
            if (!controller.isGoogleConfigured)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'GOOGLE_WEB_CLIENT_ID belum diisi. Ikuti docs/SETUP.md lalu jalankan ulang aplikasi.',
                  style: TextStyle(fontSize: 12.5),
                ),
              ),
            Obx(
              () => PrimaryButton(
                label: 'Hubungkan Gmail',
                icon: Icons.link_rounded,
                isLoading: controller.isConnecting.value,
                onPressed: controller.connect,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Connected extends StatelessWidget {
  const _Connected({required this.controller});

  final GmailSyncController controller;

  @override
  Widget build(BuildContext context) {
    // Obx di sini agar status sinkron dan hasil impor ikut diperbarui.
    return Obx(() => _buildContent(context));
  }

  Widget _buildContent(BuildContext context) {
    final importer = controller.importer;
    final last = controller.gmail.lastSync.value;
    final running = importer.isRunning.value;
    final result = importer.lastResult.value;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.income.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.verified_rounded,
                        color: AppColors.income,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            controller.gmail.connectedEmail.value ?? '',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            last == null
                                ? 'Belum pernah sinkron'
                                : 'Sinkron terakhir ${Fmt.dateTime(last)}',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Theme.of(context).hintColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Putuskan',
                      onPressed: running ? null : controller.confirmDisconnect,
                      icon: const Icon(Icons.link_off_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                if (running) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: importer.progress.value <= 0
                          ? null
                          : importer.progress.value,
                      minHeight: 8,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    importer.status.value,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: Theme.of(context).hintColor,
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                PrimaryButton(
                  label: running ? 'Sedang sinkron...' : 'Sinkronkan sekarang',
                  icon: Icons.sync_rounded,
                  isLoading: running,
                  onPressed: () => controller.syncNow(),
                ),
              ],
            ),
          ),
        ),
        if (result != null) ...[
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _Stat(
                  label: 'Email diperiksa',
                  value: '${result.scanned}',
                  color: AppColors.secondary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _Stat(
                  label: 'Baru tercatat',
                  value: '${result.imported.length}',
                  color: AppColors.income,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _Stat(
                  label: 'Total',
                  value: Fmt.compact(result.total),
                  color: AppColors.expense,
                ),
              ),
            ],
          ),
          if (result.imported.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text(
              'Hasil impor terakhir',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
            ),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: [
                  for (final t in result.imported.take(10))
                    TransactionTile(
                      transaction: t,
                      category: controller.categoryOf(t.categoryId),
                      showDate: true,
                      onTap: () => controller.openTransaction(t),
                    ),
                ],
              ),
            ),
          ],
        ],
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, required this.color});

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 11.5)),
        ],
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.number, required this.text});

  final int number;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 12,
            backgroundColor: AppColors.primary,
            child: Text(
              '$number',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(height: 1.4))),
        ],
      ),
    );
  }
}

class _SupportedFormats extends StatelessWidget {
  const _SupportedFormats();

  @override
  Widget build(BuildContext context) {
    const items = [
      (Icons.qr_code_2_rounded, 'QRIS Payment'),
      (Icons.swap_horiz_rounded, 'Transfer ke rekening BCA'),
      (Icons.account_balance_rounded, 'Virtual Account (DANA, dll)'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Jenis transaksi yang dikenali',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final item in items)
              Chip(avatar: Icon(item.$1, size: 18), label: Text(item.$2)),
          ],
        ),
      ],
    );
  }
}

class _PrivacyNote extends StatelessWidget {
  const _PrivacyNote();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.lock_rounded, color: Theme.of(context).hintColor),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Hanya email dari BCA yang dibaca, langsung di perangkat kamu. Isi email tidak disimpan, yang disimpan hanya nominal, waktu, tujuan, dan nomor referensi transaksi.',
              style: TextStyle(fontSize: 12.5, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}
