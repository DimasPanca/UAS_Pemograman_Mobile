/// Validasi form yang dipakai di seluruh aplikasi.
class Validators {
  Validators._();

  static final _emailRegex = RegExp(r'^[\w.+-]+@[\w-]+(\.[\w-]+)+$');

  static String? required(String? value, {String field = 'Kolom ini'}) {
    if (value == null || value.trim().isEmpty) return '$field wajib diisi';
    return null;
  }

  static String? name(String? value) {
    final empty = required(value, field: 'Nama');
    if (empty != null) return empty;
    if (value!.trim().length < 3) return 'Nama minimal 3 karakter';
    return null;
  }

  static String? email(String? value) {
    final empty = required(value, field: 'Email');
    if (empty != null) return empty;
    if (!_emailRegex.hasMatch(value!.trim())) return 'Format email tidak valid';
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) return 'Kata sandi wajib diisi';
    if (value.length < 6) return 'Kata sandi minimal 6 karakter';
    return null;
  }

  static String? confirmPassword(String? value, String original) {
    if (value == null || value.isEmpty) return 'Ulangi kata sandi';
    if (value != original) return 'Kata sandi tidak sama';
    return null;
  }

  /// Nominal boleh berisi titik pemisah ribuan, misalnya "65.000".
  static String? amount(String? value) {
    final digits = (value ?? '').replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return 'Nominal wajib diisi';
    final number = int.tryParse(digits);
    if (number == null || number <= 0) return 'Nominal harus lebih dari 0';
    if (number > 999999999999) return 'Nominal terlalu besar';
    return null;
  }
}
