import 'package:flutter/material.dart';

import '../../core/utils/collection_ext.dart';

/// Status sinkronisasi data lokal dengan server.
class SyncStatus {
  SyncStatus._();

  static const synced = 'synced';
  static const pending = 'pending';
  static const deleted = 'deleted';
}

/// Metode pembayaran.
class TxChannel {
  TxChannel._();

  static const manual = 'manual';
  static const qris = 'qris';
  static const transfer = 'transfer';
  static const virtualAccount = 'virtual_account';
  static const other = 'other';

  static const values = [manual, qris, transfer, virtualAccount, other];

  static String label(String channel) {
    switch (channel) {
      case qris:
        return 'QRIS';
      case transfer:
        return 'Transfer';
      case virtualAccount:
        return 'Virtual Account';
      case other:
        return 'Lainnya';
      default:
        return 'Tunai / Manual';
    }
  }

  static IconData icon(String channel) {
    switch (channel) {
      case qris:
        return Icons.qr_code_2_rounded;
      case transfer:
        return Icons.swap_horiz_rounded;
      case virtualAccount:
        return Icons.account_balance_rounded;
      case other:
        return Icons.more_horiz_rounded;
      default:
        return Icons.edit_note_rounded;
    }
  }
}

class TransactionModel {
  const TransactionModel({
    required this.id,
    required this.userId,
    required this.type,
    required this.amount,
    required this.title,
    required this.occurredAt,
    this.categoryId,
    this.note,
    this.merchant,
    this.channel = TxChannel.manual,
    this.source = 'manual',
    this.referenceNo,
    this.updatedAt,
    this.syncStatus = SyncStatus.synced,
  });

  final String id;
  final String userId;
  final String? categoryId;

  /// 'income' atau 'expense'
  final String type;
  final double amount;
  final String title;
  final String? note;
  final String? merchant;
  final String channel;

  /// 'manual' atau 'gmail'
  final String source;
  final String? referenceNo;
  final DateTime occurredAt;
  final DateTime? updatedAt;
  final String syncStatus;

  bool get isIncome => type == 'income';
  bool get isFromGmail => source == 'gmail';
  bool get isSynced => syncStatus == SyncStatus.synced;
  double get signedAmount => isIncome ? amount : -amount;

  factory TransactionModel.fromMap(Map<String, dynamic> map) {
    return TransactionModel(
      id: map['id'] as String,
      userId: map['user_id'] as String,
      categoryId: map['category_id'] as String?,
      type: map['type'] as String,
      amount: toDoubleOrNull(map['amount']) ?? 0,
      title: map['title'] as String,
      note: map['note'] as String?,
      merchant: map['merchant'] as String?,
      channel: (map['channel'] as String?) ?? TxChannel.manual,
      source: (map['source'] as String?) ?? 'manual',
      referenceNo: map['reference_no'] as String?,
      occurredAt: DateTime.parse(map['occurred_at'] as String).toLocal(),
      updatedAt: map['updated_at'] == null
          ? null
          : DateTime.tryParse(map['updated_at'] as String)?.toLocal(),
      syncStatus: (map['sync_status'] as String?) ?? SyncStatus.synced,
    );
  }

  /// Data yang dikirim ke Supabase.
  Map<String, dynamic> toRemoteMap() => {
        'id': id,
        'user_id': userId,
        'category_id': categoryId,
        'type': type,
        'amount': amount,
        'title': title,
        'note': note,
        'merchant': merchant,
        'channel': channel,
        'source': source,
        'reference_no': referenceNo,
        'occurred_at': occurredAt.toUtc().toIso8601String(),
      };

  /// Data yang disimpan di SQLite (ditambah status sinkron).
  Map<String, dynamic> toLocalMap() => {
        ...toRemoteMap(),
        'updated_at': (updatedAt ?? DateTime.now()).toUtc().toIso8601String(),
        'sync_status': syncStatus,
      };

  TransactionModel copyWith({
    String? userId,
    String? categoryId,
    bool clearCategory = false,
    String? type,
    double? amount,
    String? title,
    String? note,
    String? merchant,
    String? channel,
    String? source,
    String? referenceNo,
    DateTime? occurredAt,
    DateTime? updatedAt,
    String? syncStatus,
  }) {
    return TransactionModel(
      id: id,
      userId: userId ?? this.userId,
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      type: type ?? this.type,
      amount: amount ?? this.amount,
      title: title ?? this.title,
      note: note ?? this.note,
      merchant: merchant ?? this.merchant,
      channel: channel ?? this.channel,
      source: source ?? this.source,
      referenceNo: referenceNo ?? this.referenceNo,
      occurredAt: occurredAt ?? this.occurredAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }
}
