import 'dart:math';

import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

/// Gauge setengah lingkaran untuk persentase uang yang berhasil disisihkan.
class SavingsGauge extends StatelessWidget {
  const SavingsGauge({super.key, required this.rate, this.size = 150});

  /// -1..1, null jika belum ada pemasukan.
  final double? rate;
  final double size;

  Color get _color {
    final r = rate ?? 0;
    if (r < 0) return AppColors.expense;
    if (r < 0.2) return AppColors.warning;
    return AppColors.income;
  }

  String get _label {
    final r = rate;
    if (r == null) return 'Belum ada pemasukan';
    if (r < 0) return 'Pengeluaran melebihi pemasukan';
    if (r < 0.2) return 'Masih bisa lebih hemat';
    return 'Keuangan sehat';
  }

  @override
  Widget build(BuildContext context) {
    final value = (rate ?? 0).clamp(0.0, 1.0).toDouble();
    return Column(
      children: [
        SizedBox(
          width: size,
          height: size * 0.62,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: value),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (context, animated, _) => CustomPaint(
              painter: _GaugePainter(
                value: animated,
                color: _color,
                track: Theme.of(context).dividerColor,
              ),
              child: Align(
                alignment: const Alignment(0, 0.9),
                child: Text(
                  rate == null ? '-' : '${((rate ?? 0) * 100).round()}%',
                  style: TextStyle(
                    fontSize: size * 0.17,
                    fontWeight: FontWeight.w800,
                    color: _color,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          _label,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor),
        ),
      ],
    );
  }
}

class _GaugePainter extends CustomPainter {
  _GaugePainter({
    required this.value,
    required this.color,
    required this.track,
  });

  final double value;
  final Color color;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.09;
    final rect = Rect.fromCircle(
      center: Offset(size.width / 2, size.height - stroke / 2),
      radius: size.width / 2 - stroke / 2,
    );
    final base = Paint()
      ..color = track
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    final fill = Paint()
      ..shader = SweepGradient(
        startAngle: pi,
        endAngle: 2 * pi,
        colors: [color.withValues(alpha: 0.55), color],
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, pi, pi, false, base);
    if (value > 0) canvas.drawArc(rect, pi, pi * value, false, fill);
  }

  @override
  bool shouldRepaint(covariant _GaugePainter old) =>
      old.value != value || old.color != color || old.track != track;
}
