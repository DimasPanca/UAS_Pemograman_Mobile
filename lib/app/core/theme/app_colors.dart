import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const primary = Color(0xFF4F46E5);
  static const primaryDark = Color(0xFF3730A3);
  static const violet = Color(0xFF7C3AED);
  static const secondary = Color(0xFF06B6D4);

  static const income = Color(0xFF10B981);
  static const expense = Color(0xFFEF4444);
  static const warning = Color(0xFFF59E0B);

  static const surfaceLight = Color(0xFFF5F6FB);
  static const surfaceDark = Color(0xFF0E1120);
  static const cardDark = Color(0xFF181C30);

  static const textMuted = Color(0xFF6B7280);

  static const heroGradient = LinearGradient(
    colors: [Color(0xFF4F46E5), Color(0xFF7C3AED), Color(0xFF0EA5E9)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const incomeGradient = LinearGradient(
    colors: [Color(0xFF34D399), Color(0xFF059669)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const expenseGradient = LinearGradient(
    colors: [Color(0xFFFB7185), Color(0xFFDC2626)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Palet warna untuk grafik dan kategori.
  static const chartPalette = <Color>[
    Color(0xFF6366F1),
    Color(0xFFF97316),
    Color(0xFF10B981),
    Color(0xFFEC4899),
    Color(0xFF0EA5E9),
    Color(0xFFF59E0B),
    Color(0xFF8B5CF6),
    Color(0xFF14B8A6),
    Color(0xFFEF4444),
    Color(0xFF84CC16),
    Color(0xFF64748B),
    Color(0xFFA855F7),
  ];

  /// Mengubah string hex seperti "#4F46E5" menjadi [Color].
  static Color fromHex(String? hex, {Color fallback = primary}) {
    if (hex == null) return fallback;
    final cleaned = hex.replaceAll('#', '').trim();
    if (cleaned.length != 6) return fallback;
    final value = int.tryParse('FF$cleaned', radix: 16);
    return value == null ? fallback : Color(value);
  }
}
