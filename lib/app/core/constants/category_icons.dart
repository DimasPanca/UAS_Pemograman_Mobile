import 'package:flutter/material.dart';

/// Ikon kategori disimpan di database sebagai string key.
/// Map ini harus berisi IconData konstan agar tree-shaking ikon
/// saat build release tetap berjalan.
class CategoryIcons {
  CategoryIcons._();

  static const Map<String, IconData> all = {
    'restaurant': Icons.restaurant_rounded,
    'coffee': Icons.coffee_rounded,
    'shopping_basket': Icons.shopping_basket_rounded,
    'checkroom': Icons.checkroom_rounded,
    'directions_car': Icons.directions_car_rounded,
    'flight': Icons.flight_rounded,
    'receipt_long': Icons.receipt_long_rounded,
    'phone_android': Icons.phone_android_rounded,
    'account_balance_wallet': Icons.account_balance_wallet_rounded,
    'swap_horiz': Icons.swap_horiz_rounded,
    'movie': Icons.movie_rounded,
    'sports_esports': Icons.sports_esports_rounded,
    'local_hospital': Icons.local_hospital_rounded,
    'fitness_center': Icons.fitness_center_rounded,
    'school': Icons.school_rounded,
    'home': Icons.home_rounded,
    'pets': Icons.pets_rounded,
    'card_giftcard': Icons.card_giftcard_rounded,
    'volunteer_activism': Icons.volunteer_activism_rounded,
    'payments': Icons.payments_rounded,
    'savings': Icons.savings_rounded,
    'work': Icons.work_rounded,
    'call_received': Icons.call_received_rounded,
    'category': Icons.category_rounded,
  };

  static IconData of(String? key) => all[key] ?? Icons.category_rounded;

  static const colors = <String>[
    '#6366F1',
    '#F97316',
    '#10B981',
    '#EC4899',
    '#0EA5E9',
    '#F59E0B',
    '#8B5CF6',
    '#14B8A6',
    '#EF4444',
    '#84CC16',
    '#64748B',
    '#A855F7',
  ];
}
