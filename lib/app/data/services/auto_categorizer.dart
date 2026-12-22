import 'dart:convert';

import 'package:get/get.dart';

import '../models/category_model.dart';
import '../models/parsed_bank_transaction.dart';
import 'storage_service.dart';

/// Menebak kategori untuk transaksi hasil impor email.
///
/// Urutan:
/// 1. Aturan yang dipelajari dari koreksi pengguna (merchant -> kategori).
/// 2. Kata kunci bawaan (Indomaret -> Belanja Harian, DANA -> Top-up, dst).
/// 3. Transfer ke orang -> Transfer Keluar.
/// 4. Sisanya -> Lainnya.
class AutoCategorizer {
  AutoCategorizer({StorageService? storage}) : _storage = storage;

  final StorageService? _storage;
  static const _kLearned = 'auto_category_rules';

  static const Map<String, List<String>> keywordRules = {
    'Top-up E-Wallet': [
      'DANA', 'OVO', 'GOPAY', 'SHOPEEPAY', 'LINKAJA', 'ESPAY', 'FLIP',
      'ASTRAPAY', 'ISAKU',
    ],
    'Belanja Harian': [
      'INDOMARET', 'ALFAMART', 'ALFAMIDI', 'SUPERINDO', 'HYPERMART',
      'LOTTE', 'TRANSMART', 'GIANT', 'HERO', 'YOMART', 'TOSERBA', 'MINIMARKET',
    ],
    'Makan & Minum': [
      'KOPI', 'COFFEE', 'CAFE', 'KAFE', 'RESTO', 'RESTORAN', 'WARUNG', 'WARTEG',
      'BAKSO', 'MIE', 'AYAM', 'SATE', 'MCDONALD', 'KFC', 'STARBUCKS', 'JANJI JIWA',
      'CHATIME', 'MIXUE', 'RICHEESE', 'SOLARIA', 'GEPREK', 'BAKERY', 'FOOD',
      'MAKAN', 'NASI', 'PIZZA', 'BURGER',
    ],
    'Transportasi': [
      'GRAB', 'GOJEK', 'MAXIM', 'KAI', 'KCI', 'KRL', 'TRANSJAKARTA',
      'PERTAMINA', 'SPBU', 'SHELL', 'PARKIR', 'TOL', 'TRAVELOKA', 'TIKET',
    ],
    'Tagihan & Pulsa': [
      'PLN', 'PDAM', 'TELKOM', 'INDIHOME', 'BPJS', 'PULSA', 'TELKOMSEL',
      'INDOSAT', 'XL', 'AXIS', 'SMARTFREN', 'BIZNET', 'FIRST MEDIA', 'TOKEN',
    ],
    'Kesehatan': ['APOTEK', 'APOTIK', 'KIMIA FARMA', 'KLINIK', 'GUARDIAN', 'HALODOC'],
    'Hiburan': ['NETFLIX', 'SPOTIFY', 'CGV', 'XXI', 'CINEPOLIS', 'STEAM', 'YOUTUBE'],
    'Pendidikan': ['UNIVERSITAS', 'UNTIRTA', 'KAMPUS', 'SEKOLAH', 'GRAMEDIA', 'KURSUS'],
  };

  /// Nama kategori yang disarankan untuk transaksi [t].
  String suggestName(ParsedBankTransaction t) {
    final haystack =
        ' ${t.merchant ?? ''} ${t.title} ${t.merchantLocation ?? ''} '.toUpperCase();
    for (final entry in keywordRules.entries) {
      for (final keyword in entry.value) {
        if (_containsWord(haystack, keyword)) return entry.key;
      }
    }
    if (t.channel == 'transfer') return 'Transfer Keluar';
    return 'Lainnya';
  }

  /// Memilih kategori pengeluaran yang paling cocok dari daftar milik pengguna.
  CategoryModel? resolve(
    ParsedBankTransaction t,
    List<CategoryModel> expenseCategories,
  ) {
    if (expenseCategories.isEmpty) return null;

    final learnedId = learnedRules()[merchantKey(t.merchant)];
    if (learnedId != null) {
      for (final c in expenseCategories) {
        if (c.id == learnedId) return c;
      }
    }

    final name = suggestName(t).toLowerCase();
    CategoryModel? fallback;
    for (final c in expenseCategories) {
      final lower = c.name.toLowerCase();
      if (lower == name) return c;
      if (lower == 'lainnya') fallback = c;
    }
    return fallback ?? expenseCategories.first;
  }

  /// Simpan koreksi pengguna supaya impor berikutnya memakai kategori ini.
  Future<void> learn(String? merchant, String categoryId) async {
    final storage = _storage ?? Get.find<StorageService>();
    final key = merchantKey(merchant);
    if (key.isEmpty) return;
    final rules = learnedRules()..[key] = categoryId;
    await storage.setString(_kLearned, jsonEncode(rules));
  }

  Map<String, String> learnedRules() {
    final storage = _storage ??
        (Get.isRegistered<StorageService>() ? Get.find<StorageService>() : null);
    final raw = storage?.getString(_kLearned);
    if (raw == null) return {};
    try {
      return Map<String, String>.from(jsonDecode(raw) as Map);
    } catch (_) {
      return {};
    }
  }

  static String merchantKey(String? merchant) =>
      (merchant ?? '').trim().toUpperCase();

  static bool _containsWord(String haystack, String keyword) {
    final pattern = RegExp('(^|[^A-Z0-9])${RegExp.escape(keyword)}([^A-Z0-9]|\$)');
    return pattern.hasMatch(haystack);
  }
}
