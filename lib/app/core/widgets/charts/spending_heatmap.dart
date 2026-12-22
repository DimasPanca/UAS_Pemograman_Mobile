import 'dart:math';

import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../utils/formatters.dart';

/// Kalender pengeluaran: semakin pekat warnanya, semakin besar
/// pengeluaran pada tanggal tersebut.
class SpendingHeatmap extends StatelessWidget {
  const SpendingHeatmap({
    super.key,
    required this.month,
    required this.dailyValues,
    this.color = AppColors.expense,
  });

  final DateTime month;

  /// Indeks 0 = tanggal 1.
  final List<double> dailyValues;
  final Color color;

  static const _weekdays = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

  @override
  Widget build(BuildContext context) {
    final firstWeekday = DateTime(month.year, month.month, 1).weekday; // 1 = Senin
    final leading = firstWeekday - 1;
    final maxValue = dailyValues.fold<double>(0, (m, v) => max(m, v));
    final today = DateTime.now();
    final cellCount = leading + dailyValues.length;
    final rows = (cellCount / 7).ceil();
    final empty = Theme.of(context).dividerColor.withValues(alpha: 0.5);

    return Column(
      children: [
        Row(
          children: [
            for (final d in _weekdays)
              Expanded(
                child: Center(
                  child: Text(
                    d,
                    style: TextStyle(
                      fontSize: 11,
                      color: Theme.of(context).hintColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        for (var r = 0; r < rows; r++)
          Row(
            children: [
              for (var c = 0; c < 7; c++)
                Expanded(
                  child: _cell(
                    context,
                    index: r * 7 + c - leading,
                    maxValue: maxValue,
                    today: today,
                    empty: empty,
                  ),
                ),
            ],
          ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(
              'Sedikit',
              style: TextStyle(fontSize: 11, color: Theme.of(context).hintColor),
            ),
            const SizedBox(width: 6),
            for (final a in [0.15, 0.35, 0.6, 0.85, 1.0])
              Container(
                width: 14,
                height: 14,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: a),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            const SizedBox(width: 6),
            Text(
              'Banyak',
              style: TextStyle(fontSize: 11, color: Theme.of(context).hintColor),
            ),
          ],
        ),
      ],
    );
  }

  Widget _cell(
    BuildContext context, {
    required int index,
    required double maxValue,
    required DateTime today,
    required Color empty,
  }) {
    if (index < 0 || index >= dailyValues.length) {
      return const AspectRatio(aspectRatio: 1, child: SizedBox());
    }
    final day = index + 1;
    final value = dailyValues[index];
    final isFuture = DateTime(month.year, month.month, day).isAfter(today);
    final intensity = maxValue <= 0 ? 0.0 : value / maxValue;
    final isToday = month.year == today.year &&
        month.month == today.month &&
        day == today.day;

    final bg = value <= 0
        ? empty
        : color.withValues(alpha: 0.15 + 0.85 * intensity);
    final textColor = intensity > 0.5 ? Colors.white : null;

    return AspectRatio(
      aspectRatio: 1,
      child: Tooltip(
        message: value > 0
            ? '$day ${Fmt.shortMonth(month)}: ${Fmt.currency(value)}'
            : '$day ${Fmt.shortMonth(month)}: tidak ada pengeluaran',
        child: Container(
          margin: const EdgeInsets.all(2.5),
          decoration: BoxDecoration(
            color: isFuture ? Colors.transparent : bg,
            borderRadius: BorderRadius.circular(8),
            border: isToday
                ? Border.all(color: AppColors.primary, width: 2)
                : null,
          ),
          child: Center(
            child: Text(
              '$day',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: isFuture ? Theme.of(context).hintColor : textColor,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
