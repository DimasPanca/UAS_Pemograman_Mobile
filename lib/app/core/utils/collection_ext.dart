extension FindFirstX<T> on Iterable<T> {
  /// Mengembalikan elemen pertama yang cocok, atau null jika tidak ada.
  T? findFirst(bool Function(T item) test) {
    for (final item in this) {
      if (test(item)) return item;
    }
    return null;
  }
}

/// Mengubah nilai dari database (num atau String) menjadi double.
double? toDoubleOrNull(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString());
}
