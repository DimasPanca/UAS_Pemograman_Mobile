import 'package:intl/intl.dart';

/// Kumpulan format angka dan tanggal (locale Indonesia).
/// Pastikan initializeDateFormatting('id_ID') sudah dipanggil di main().
class Fmt {
  Fmt._();

  static final _currency =
      NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
  static final _number = NumberFormat.decimalPattern('id_ID');

  static String currency(num value) => _currency.format(value);

  static String signedCurrency(num value, {required bool isIncome}) =>
      '${isIncome ? '+' : '-'}${currency(value.abs())}';

  static String number(num value) => _number.format(value);

  /// Format ringkas untuk label grafik: 1,2 jt, 850 rb, dst.
  static String compact(num value) {
    final v = value.abs();
    final sign = value < 0 ? '-' : '';
    if (v >= 1000000000) return '$sign${_trim(v / 1000000000)} M';
    if (v >= 1000000) return '$sign${_trim(v / 1000000)} jt';
    if (v >= 1000) return '$sign${_trim(v / 1000)} rb';
    return '$sign${v.toStringAsFixed(0)}';
  }

  static String _trim(double v) {
    final text = v.toStringAsFixed(v >= 100 ? 0 : 1);
    return text.endsWith('.0')
        ? text.substring(0, text.length - 2)
        : text.replaceAll('.', ',');
  }

  static String date(DateTime d) => DateFormat('d MMM yyyy', 'id_ID').format(d);

  static String dateTime(DateTime d) =>
      DateFormat('d MMM yyyy, HH:mm', 'id_ID').format(d);

  static String time(DateTime d) => DateFormat('HH:mm', 'id_ID').format(d);

  static String monthYear(DateTime d) =>
      DateFormat('MMMM yyyy', 'id_ID').format(d);

  static String shortMonth(DateTime d) => DateFormat('MMM', 'id_ID').format(d);

  static String dayHeader(DateTime d) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(d.year, d.month, d.day);
    final diff = today.difference(day).inDays;
    if (diff == 0) return 'Hari ini';
    if (diff == 1) return 'Kemarin';
    return DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(d);
  }

  static String greeting([DateTime? at]) {
    final hour = (at ?? DateTime.now()).hour;
    if (hour < 11) return 'Selamat pagi';
    if (hour < 15) return 'Selamat siang';
    if (hour < 18) return 'Selamat sore';
    return 'Selamat malam';
  }

  static String initials(String name) {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }
}
