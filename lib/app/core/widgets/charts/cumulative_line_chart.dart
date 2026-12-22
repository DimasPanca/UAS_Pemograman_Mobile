import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../utils/formatters.dart';
import 'chart_card.dart';

/// Perbandingan akumulasi pengeluaran bulan ini dengan bulan lalu.
class CumulativeLineChart extends StatelessWidget {
  const CumulativeLineChart({
    super.key,
    required this.current,
    required this.previous,
    required this.todayIndex,
  });

  /// Akumulasi bulan ini (indeks 0 = tanggal 1).
  final List<double> current;

  /// Akumulasi bulan lalu.
  final List<double> previous;

  /// Garis bulan ini hanya digambar sampai hari ini.
  final int todayIndex;

  @override
  Widget build(BuildContext context) {
    final upTo = min(todayIndex, current.length - 1);
    final currentSpots = [
      for (var i = 0; i <= upTo; i++) FlSpot(i + 1.0, current[i]),
    ];
    final previousSpots = [
      for (var i = 0; i < previous.length; i++) FlSpot(i + 1.0, previous[i]),
    ];
    final maxValue = [...current.take(upTo + 1), ...previous]
        .fold<double>(0, (m, v) => max(m, v));
    final maxY = maxValue <= 0 ? 100000.0 : maxValue * 1.15;
    final maxX = max(current.length, previous.length).toDouble();
    final hint = Theme.of(context).hintColor;
    const primary = AppColors.primary;
    const muted = Color(0xFF94A3B8);

    return Column(
      children: [
        SizedBox(
          height: 200,
          child: LineChart(
            LineChartData(
              minX: 1,
              maxX: maxX,
              minY: 0,
              maxY: maxY,
              lineTouchData: LineTouchData(
                touchTooltipData: LineTouchTooltipData(
                  getTooltipColor: (spot) => const Color(0xFF1F2937),
                  getTooltipItems: (spots) => spots
                      .map(
                        (s) => LineTooltipItem(
                          '${s.barIndex == 0 ? 'Bulan lalu' : 'Bulan ini'} '
                          'tgl ${s.x.toInt()}\n${Fmt.currency(s.y)}',
                          TextStyle(
                            color: s.barIndex == 0 ? muted : Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval: maxY / 4,
                getDrawingHorizontalLine: (value) => FlLine(
                  color: Theme.of(context).dividerColor,
                  strokeWidth: 1,
                  dashArray: const [4, 4],
                ),
              ),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 44,
                    interval: maxY / 4,
                    getTitlesWidget: (value, meta) => Text(
                      Fmt.compact(value),
                      style: TextStyle(fontSize: 10, color: hint),
                    ),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 24,
                    interval: 5,
                    getTitlesWidget: (value, meta) => Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        value.toInt().toString(),
                        style: TextStyle(fontSize: 10, color: hint),
                      ),
                    ),
                  ),
                ),
              ),
              lineBarsData: [
                LineChartBarData(
                  spots: previousSpots,
                  isCurved: true,
                  preventCurveOverShooting: true,
                  color: muted,
                  barWidth: 2,
                  dashArray: const [6, 4],
                  dotData: const FlDotData(show: false),
                ),
                LineChartBarData(
                  spots: currentSpots,
                  isCurved: true,
                  preventCurveOverShooting: true,
                  color: primary,
                  barWidth: 3.5,
                  isStrokeCapRound: true,
                  dotData: const FlDotData(show: false),
                  belowBarData: BarAreaData(
                    show: true,
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        primary.withValues(alpha: 0.30),
                        primary.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            LegendDot(color: primary, label: 'Bulan ini'),
            SizedBox(width: 18),
            LegendDot(color: muted, label: 'Bulan lalu', dashed: true),
          ],
        ),
      ],
    );
  }
}
