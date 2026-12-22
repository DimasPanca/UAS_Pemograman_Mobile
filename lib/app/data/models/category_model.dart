import 'package:flutter/material.dart';

import '../../core/constants/category_icons.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/collection_ext.dart';

class CategoryModel {
  const CategoryModel({
    required this.id,
    required this.userId,
    required this.name,
    required this.type,
    required this.icon,
    required this.color,
    this.monthlyLimit,
  });

  final String id;
  final String userId;
  final String name;

  /// 'income' atau 'expense'
  final String type;
  final String icon;

  /// Hex warna, contoh "#6366F1"
  final String color;

  /// Batas pengeluaran per bulan (anggaran). Null berarti tanpa batas.
  final double? monthlyLimit;

  bool get isIncome => type == 'income';
  IconData get iconData => CategoryIcons.of(icon);
  Color get colorValue => AppColors.fromHex(color);
  bool get hasLimit => monthlyLimit != null && monthlyLimit! > 0;

  factory CategoryModel.fromMap(Map<String, dynamic> map) {
    return CategoryModel(
      id: map['id'] as String,
      userId: map['user_id'] as String,
      name: map['name'] as String,
      type: map['type'] as String,
      icon: (map['icon'] as String?) ?? 'category',
      color: (map['color'] as String?) ?? '#6366F1',
      monthlyLimit: toDoubleOrNull(map['monthly_limit']),
    );
  }

  /// Dipakai untuk Supabase maupun SQLite karena nama kolomnya sama.
  Map<String, dynamic> toMap() => {
        'id': id,
        'user_id': userId,
        'name': name,
        'type': type,
        'icon': icon,
        'color': color,
        'monthly_limit': monthlyLimit,
      };

  CategoryModel copyWith({
    String? id,
    String? name,
    String? type,
    String? icon,
    String? color,
    double? monthlyLimit,
    bool clearLimit = false,
  }) {
    return CategoryModel(
      id: id ?? this.id,
      userId: userId,
      name: name ?? this.name,
      type: type ?? this.type,
      icon: icon ?? this.icon,
      color: color ?? this.color,
      monthlyLimit: clearLimit ? null : (monthlyLimit ?? this.monthlyLimit),
    );
  }
}
