import 'package:flutter/material.dart';

import '../../../data/models/transaction_model.dart';
import '../../../data/services/finance_analytics.dart';
import '../../theme/app_colors.dart';
import '../../utils/formatters.dart';

/// Peringkat merchant atau tujuan transfer dengan pengeluaran terbesar.
class TopMerchantsBars extends StatelessWidget {
  const TopMerchantsBars({super.key, required this.items});

  final List<MerchantStat> items;

  @override
  Widget build(BuildContext context) {
    final top = items.isEmpty ? 1.0 : items.first.amount;
    return Column(
      children: [
        for (var i = 0; i < items.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                Container(
                  width: 26,
                  height: 26,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i == 0
                        ? AppColors.warning
                        : AppColors.chartPalette[i % AppColors.chartPalette.length]
                            .withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '${i + 1}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: i == 0 ? Colors.white : null,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _pretty(items[i].name),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          Text(
                            Fmt.currency(items[i].amount),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final ratio = top <= 0 ? 0.0 : items[i].amount / top;
                          return Stack(
                            children: [
                              Container(
                                height: 8,
                                decoration: BoxDecoration(
                                  color: Theme.of(context).dividerColor,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                              Container(
                                height: 8,
                                width: constraints.maxWidth * ratio,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      AppColors.chartPalette[
                                          i % AppColors.chartPalette.length],
                                      AppColors.chartPalette[(i + 1) %
                                          AppColors.chartPalette.length],
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${items[i].count}x transaksi',
                        style: TextStyle(
                          fontSize: 11,
                          color: Theme.of(context).hintColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  static String _pretty(String upper) => upper
      .toLowerCase()
      .split(' ')
      .where((w) => w.isNotEmpty)
      .map((w) => '${w[0].toUpperCase()}${w.substring(1)}')
      .join(' ');
}

/// Proporsi pengeluaran per metode pembayaran dalam satu batang.
class ChannelSplitBar extends StatelessWidget {
  const ChannelSplitBar({super.key, required this.totals});

  final Map<String, double> totals;

  static const _colors = <String, Color>{
    TxChannel.qris: Color(0xFF6366F1),
    TxChannel.transfer: Color(0xFF0EA5E9),
    TxChannel.virtualAccount: Color(0xFF8B5CF6),
    TxChannel.manual: Color(0xFFF59E0B),
    TxChannel.other: Color(0xFF94A3B8),
  };

  @override
  Widget build(BuildContext context) {
    final entries = totals.entries.where((e) => e.value > 0).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final sum = entries.fold(0.0, (s, e) => s + e.value);
    if (sum <= 0) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
            height: 22,
            child: Row(
              children: [
                for (final e in entries)
                  Expanded(
                    flex: (e.value / sum * 1000).round().clamp(1, 1000).toInt(),
                    child: Container(color: _colors[e.key] ?? Colors.grey),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final e in entries)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: (_colors[e.key] ?? Colors.grey).withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      TxChannel.icon(e.key),
                      size: 16,
                      color: _colors[e.key] ?? Colors.grey,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${TxChannel.label(e.key)} ${(e.value / sum * 100).round()}%',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}
