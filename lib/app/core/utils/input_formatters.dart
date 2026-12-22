import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// Memformat input angka menjadi "65.000" saat pengguna mengetik.
class ThousandsFormatter extends TextInputFormatter {
  ThousandsFormatter();

  final _format = NumberFormat.decimalPattern('id_ID');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return const TextEditingValue();
    final trimmed = digits.length > 12 ? digits.substring(0, 12) : digits;
    final text = _format.format(int.parse(trimmed));
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  static double parse(String text) {
    final digits = text.replaceAll(RegExp(r'[^0-9]'), '');
    return digits.isEmpty ? 0 : double.parse(digits);
  }

  static String format(num value) =>
      NumberFormat.decimalPattern('id_ID').format(value.round());
}
