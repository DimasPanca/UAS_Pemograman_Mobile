import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/input_formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../data/models/transaction_model.dart';
import '../controllers/transaction_form_controller.dart';

class TransactionFormView extends GetView<TransactionFormController> {
  const TransactionFormView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(controller.isEdit ? 'Ubah transaksi' : 'Catat transaksi'),
      ),
      body: Form(
        key: controller.formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            if (controller.editing?.isFromGmail ?? false) ...[
              _GmailBanner(reference: controller.editing?.referenceNo),
              const SizedBox(height: 16),
            ],
            Obx(
              () => _TypeToggle(
                value: controller.type.value,
                onChanged: controller.setType,
              ),
            ),
            const SizedBox(height: 20),
            Obx(
              () => AppTextField(
                controller: controller.amountController,
                label: 'Nominal',
                hint: '0',
                prefixText: 'Rp ',
                keyboardType: TextInputType.number,
                inputFormatters: [ThousandsFormatter()],
                validator: Validators.amount,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: controller.type.value == 'income'
                      ? AppColors.income
                      : AppColors.expense,
                ),
              ),
            ),
            const SizedBox(height: 20),
            const _Label('Kategori'),
            const SizedBox(height: 10),
            Obx(
              () => Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final c in controller.categories)
                    _CategoryChoice(
                      name: c.name,
                      icon: c.iconData,
                      color: c.colorValue,
                      selected: controller.selectedCategoryId.value == c.id,
                      onTap: () => controller.selectCategory(c),
                    ),
                ],
              ),
            ),
            Obx(
              () => controller.categoryError.value == null
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: const EdgeInsets.only(top: 8, left: 4),
                      child: Text(
                        controller.categoryError.value!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                          fontSize: 12,
                        ),
                      ),
                    ),
            ),
            const SizedBox(height: 20),
            AppTextField(
              controller: controller.titleController,
              label: 'Judul',
              hint: 'Contoh: Makan siang',
              prefixIcon: Icons.short_text_rounded,
              textCapitalization: TextCapitalization.sentences,
              maxLength: 120,
              validator: (v) => Validators.required(v, field: 'Judul'),
            ),
            const SizedBox(height: 8),
            const _Label('Waktu'),
            const SizedBox(height: 8),
            Obx(
              () => _PickerTile(
                icon: Icons.event_rounded,
                text: Fmt.dateTime(controller.occurredAt.value),
                onTap: () => controller.pickDateTime(context),
              ),
            ),
            const SizedBox(height: 20),
            const _Label('Metode pembayaran'),
            const SizedBox(height: 10),
            Obx(
              () => Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final ch in TxChannel.values)
                    ChoiceChip(
                      avatar: Icon(TxChannel.icon(ch), size: 18),
                      label: Text(TxChannel.label(ch)),
                      selected: controller.channel.value == ch,
                      onSelected: (_) => controller.setChannel(ch),
                      showCheckmark: false,
                    ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            AppTextField(
              controller: controller.merchantController,
              label: 'Merchant / tujuan (opsional)',
              hint: 'Contoh: Indomaret, nama penerima',
              prefixIcon: Icons.storefront_rounded,
              textCapitalization: TextCapitalization.words,
            ),
            const SizedBox(height: 18),
            AppTextField(
              controller: controller.noteController,
              label: 'Catatan (opsional)',
              hint: 'Tambahkan keterangan',
              prefixIcon: Icons.notes_rounded,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 28),
            Obx(
              () => PrimaryButton(
                label: controller.isEdit ? 'Simpan perubahan' : 'Simpan',
                icon: Icons.check_rounded,
                isLoading: controller.isSaving.value,
                onPressed: controller.save,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context)
          .textTheme
          .labelLarge
          ?.copyWith(fontWeight: FontWeight.w600),
    );
  }
}

class _TypeToggle extends StatelessWidget {
  const _TypeToggle({required this.value, required this.onChanged});

  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget option(String type, String label, IconData icon, Color color) {
      final selected = value == type;
      return Expanded(
        child: GestureDetector(
          onTap: () => onChanged(type),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              color: selected ? color : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 18,
                  color: selected ? Colors.white : Theme.of(context).hintColor,
                ),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: selected ? Colors.white : Theme.of(context).hintColor,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          option('expense', 'Pengeluaran', Icons.north_east_rounded,
              AppColors.expense),
          option('income', 'Pemasukan', Icons.south_west_rounded,
              AppColors.income),
        ],
      ),
    );
  }
}

class _CategoryChoice extends StatelessWidget {
  const _CategoryChoice({
    required this.name,
    required this.icon,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final IconData icon;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? color : color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? color : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: selected ? Colors.white : color),
            const SizedBox(width: 6),
            Text(
              name,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PickerTile extends StatelessWidget {
  const _PickerTile({
    required this.icon,
    required this.text,
    required this.onTap,
  });

  final IconData icon;
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: InputDecorator(
        decoration: InputDecoration(
          prefixIcon: Icon(icon),
          suffixIcon: const Icon(Icons.expand_more_rounded),
        ),
        child: Text(text, style: const TextStyle(fontSize: 15)),
      ),
    );
  }
}

class _GmailBanner extends StatelessWidget {
  const _GmailBanner({this.reference});

  final String? reference;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(Icons.mark_email_read_rounded, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Transaksi ini diimpor dari email BCA'
              '${reference == null ? '' : ' (ref. $reference)'}. '
              'Kamu tetap bisa mengubah kategori dan catatannya.',
              style: const TextStyle(fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
