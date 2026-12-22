import '../models/parsed_bank_transaction.dart';

/// Membaca email notifikasi transaksi myBCA.
///
/// Format yang didukung (berdasarkan contoh email asli):
/// - QRIS Payment            (label "Transaction Type")
/// - Transfer to BCA Account (label "Transfer Type")
/// - Transfer to BCA Virtual Account
/// - Transfer lain yang memakai label serupa
///
/// Email berisi tabel "Label : Nilai". Parser mengubah HTML menjadi
/// teks biasa, lalu mengambil nilai dari setiap label yang dikenal.
class BcaEmailParser {
  const BcaEmailParser();

  /// Naikkan setiap kali parser bisa mengenali format baru, supaya email lama
  /// yang dulu dilewati dibaca ulang.
  static const version = 2;

  static const _knownLabels = <String>{
    'status',
    'transaction date',
    'transaction type',
    'transfer type',
    'source of fund',
    'bca virtual account no',
    'virtual account no',
    'name',
    'company/product name',
    'pay amount',
    'total payment',
    'description',
    'reference no',
    'reference number',
    'payment to',
    'merchant location',
    'acquirer',
    'merchant pan',
    'terminal id',
    'customer pan',
    'rrn',
    'source currency',
    'beneficiary account',
    'beneficiary bank',
    'transfer currency',
    'beneficiary name',
    'save to beneficiary list',
    'transfer amount',
    'amount',
    'remarks',
  };

  static const _months = <String, int>{
    'jan': 1,
    'feb': 2,
    'mar': 3,
    'apr': 4,
    'may': 5,
    'mei': 5,
    'jun': 6,
    'jul': 7,
    'aug': 8,
    'agu': 8,
    'agt': 8,
    'sep': 9,
    'oct': 10,
    'okt': 10,
    'nov': 11,
    'dec': 12,
    'des': 12,
  };

  /// Mengembalikan null jika email bukan notifikasi transaksi yang valid
  /// atau statusnya tidak berhasil.
  ParsedBankTransaction? parse(
    String body, {
    DateTime? fallbackDate,
    String? fallbackId,
  }) {
    final fields = extractFields(htmlToText(body));
    if (fields.isEmpty) return null;

    final status = fields['status'];
    if (status != null && !status.toLowerCase().startsWith('success')) {
      return null;
    }

    final reference = _firstNonEmpty([
      fields['reference no'],
      fields['reference number'],
      fields['rrn'],
      fallbackId,
    ]);
    if (reference == null) return null;

    final amount = parseAmount(fields['total payment']) ??
        parseAmount(fields['transfer amount']) ??
        parseAmount(fields['pay amount']) ??
        parseAmount(fields['amount']);
    if (amount == null || amount <= 0) return null;

    final occurredAt = parseDate(fields['transaction date']) ?? fallbackDate;
    if (occurredAt == null) return null;

    final rawType =
        (fields['transaction type'] ?? fields['transfer type'] ?? '').trim();
    final lowerType = rawType.toLowerCase();

    String channel;
    String? merchant;
    String title;

    if (lowerType.contains('qris')) {
      channel = 'qris';
      merchant = _clean(fields['payment to']);
      title = merchant == null ? 'Pembayaran QRIS' : 'QRIS ${titleCase(merchant)}';
    } else if (lowerType.contains('virtual account')) {
      channel = 'virtual_account';
      merchant = vaMerchant(fields['company/product name']) ??
          _clean(fields['name']);
      title = merchant == null
          ? 'Pembayaran Virtual Account'
          : 'Bayar VA ${titleCase(merchant)}';
    } else if (lowerType.contains('transfer')) {
      channel = 'transfer';
      merchant = _clean(fields['beneficiary name']) ?? _clean(fields['name']);
      title = merchant == null ? 'Transfer' : 'Transfer ke ${titleCase(merchant)}';
    } else {
      channel = 'other';
      merchant = _clean(fields['payment to']) ??
          _clean(fields['beneficiary name']) ??
          vaMerchant(fields['company/product name']);
      title = merchant != null
          ? titleCase(merchant)
          : (rawType.isEmpty ? 'Transaksi BCA' : rawType);
    }

    return ParsedBankTransaction(
      referenceNo: reference,
      occurredAt: occurredAt,
      amount: amount,
      channel: channel,
      title: title.length > 120 ? title.substring(0, 120) : title,
      rawType: rawType,
      merchant: merchant,
      merchantLocation: _clean(fields['merchant location']),
      note: _clean(fields['remarks']) ?? _clean(fields['description']),
    );
  }

  // ---------------------------------------------------------------------
  // Helper (dibuat publik agar bisa diuji)
  // ---------------------------------------------------------------------

  static final _htmlTag = RegExp(
    r'<(html|body|table|td|div|p|br|span)\b',
    caseSensitive: false,
  );

  static String htmlToText(String input) {
    var s = input;
    s = s.replaceAll(
      RegExp(r'<(style|script|head)[^>]*>[\s\S]*?</\1>', caseSensitive: false),
      ' ',
    );
    if (_htmlTag.hasMatch(s)) {
      // Di HTML, baris baru pada kode sumber hanya berarti spasi.
      s = s.replaceAll(RegExp(r'\s+'), ' ');
    }
    s = s.replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n');
    s = s.replaceAll(
      RegExp(r'</(p|div|tr|li|h[1-6]|table|tbody)>', caseSensitive: false),
      '\n',
    );
    s = s.replaceAll(RegExp(r'</t[dh]>', caseSensitive: false), '\t');
    s = s.replaceAll(RegExp(r'<[^>]+>'), '');
    s = decodeEntities(s);
    return s.replaceAll('\r', '');
  }

  static String decodeEntities(String input) {
    const named = <String, String>{
      'nbsp': ' ',
      'amp': '&',
      'lt': '<',
      'gt': '>',
      'quot': '"',
      'apos': "'",
    };
    return input.replaceAllMapped(
      RegExp(r'&(#x?[0-9a-fA-F]+|[a-zA-Z]+);'),
      (m) {
        final code = m.group(1)!;
        if (code.startsWith('#x') || code.startsWith('#X')) {
          final value = int.tryParse(code.substring(2), radix: 16);
          return value == null ? m.group(0)! : String.fromCharCode(value);
        }
        if (code.startsWith('#')) {
          final value = int.tryParse(code.substring(1));
          return value == null ? m.group(0)! : String.fromCharCode(value);
        }
        return named[code.toLowerCase()] ?? m.group(0)!;
      },
    );
  }

  /// Mengambil pasangan "Label : Nilai" dari teks email.
  /// Kunci map selalu huruf kecil tanpa titik, contoh "reference no".
  static Map<String, String> extractFields(String text) {
    final lines = text
        .split('\n')
        .map((l) => l.replaceAll(_blanks, ' ').trim())
        .where((l) => l.isNotEmpty)
        .toList();

    // Satukan label, titik dua, dan nilai yang tertulis di baris terpisah.
    final merged = <String>[];
    for (final line in lines) {
      final previous = merged.isEmpty ? '' : merged.last;
      final isValueOf = line.startsWith(':')
          ? !previous.contains(':')
          : previous.endsWith(':') &&
              !line.endsWith(':') &&
              _labelOf(previous) != null &&
              _labelOf(line) == null;
      if (previous.isNotEmpty && isValueOf) {
        merged[merged.length - 1] = '$previous $line';
      } else {
        merged.add(line);
      }
    }

    final result = <String, String>{};
    for (final line in merged) {
      final label = _labelOf(line);
      if (label == null) continue;
      result.putIfAbsent(
        label,
        () => line.substring(line.indexOf(':') + 1).trim(),
      );
    }
    return result;
  }

  /// Label yang dikenal pada baris "Label : Nilai", atau null.
  static String? _labelOf(String line) {
    final colon = line.indexOf(':');
    if (colon <= 0) return null;
    final label = normalizeLabel(line.substring(0, colon));
    return _knownLabels.contains(label) ? label : null;
  }

  /// Spasi biasa, tab, spasi tak terputus, dan karakter tak terlihat.
  static final _blanks = RegExp(r'[\s\u00A0\u200B\u200C\u200D\uFEFF]+');

  static String normalizeLabel(String label) => label
      .toLowerCase()
      .replaceAll('.', '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  /// "IDR 65,000.00" -> 65000.0, juga mendukung "Rp 65.000,00".
  static double? parseAmount(String? raw) {
    if (raw == null) return null;
    final s = raw.replaceAll(RegExp(r'[^0-9.,]'), '');
    if (s.isEmpty) return null;

    final lastDot = s.lastIndexOf('.');
    final lastComma = s.lastIndexOf(',');
    String normalized;

    if (lastDot >= 0 && lastComma >= 0) {
      normalized = lastDot > lastComma
          ? s.replaceAll(',', '')
          : s.replaceAll('.', '').replaceAll(',', '.');
    } else if (lastComma >= 0) {
      final decimals = s.length - lastComma - 1;
      final single = s.indexOf(',') == lastComma;
      normalized =
          (single && decimals == 2) ? s.replaceAll(',', '.') : s.replaceAll(',', '');
    } else if (lastDot >= 0) {
      final decimals = s.length - lastDot - 1;
      final single = s.indexOf('.') == lastDot;
      normalized = (single && decimals == 2) ? s : s.replaceAll('.', '');
    } else {
      normalized = s;
    }
    return double.tryParse(normalized);
  }

  /// "30 Nov 2026 15:59:40" (WIB) -> DateTime UTC.
  static DateTime? parseDate(String? raw) {
    if (raw == null) return null;
    final match = RegExp(
      r'(\d{1,2})\s+([A-Za-z]{3})[A-Za-z]*\.?\s+(\d{4})(?:\s+(\d{1,2})[:.](\d{2})(?:[:.](\d{2}))?)?',
    ).firstMatch(raw);
    if (match == null) return null;

    final month = _months[match.group(2)!.toLowerCase()];
    if (month == null) return null;

    final day = int.parse(match.group(1)!);
    final year = int.parse(match.group(3)!);
    final hour = int.tryParse(match.group(4) ?? '') ?? 0;
    final minute = int.tryParse(match.group(5) ?? '') ?? 0;
    final second = int.tryParse(match.group(6) ?? '') ?? 0;

    // Waktu di email BCA memakai WIB (UTC+7).
    return DateTime.utc(year, month, day, hour, minute, second)
        .subtract(const Duration(hours: 7));
  }

  /// "PT ESPAY DEBIT INDONESIA KOE / DANA" -> "DANA"
  static String? vaMerchant(String? raw) {
    final cleaned = _clean(raw);
    if (cleaned == null) return null;
    if (cleaned.contains('/')) {
      final last = cleaned.split('/').last.trim();
      if (last.isNotEmpty) return last;
    }
    return cleaned;
  }

  static String titleCase(String input) {
    return input
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .map((w) => w.length <= 3 && _keepUpper.contains(w)
            ? w.toUpperCase()
            : '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }

  static const _keepUpper = {'idm', 'pt', 'cv', 'bca', 'bri', 'bni', 'pln', 'kfc'};

  static String? _clean(String? value) {
    if (value == null) return null;
    final v = value.trim();
    if (v.isEmpty || v == '-') return null;
    return v;
  }

  static String? _firstNonEmpty(List<String?> values) {
    for (final v in values) {
      final c = _clean(v);
      if (c != null) return c;
    }
    return null;
  }
}
