import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';

import '../../core/utils/formatters.dart';
import 'storage_service.dart';

/// Notifikasi lokal: hasil impor email, peringatan anggaran,
/// dan pengingat harian untuk mencatat transaksi tunai.
class NotificationService extends GetxService {
  final _plugin = FlutterLocalNotificationsPlugin();
  StorageService get _storage => Get.find<StorageService>();

  static const _channelId = 'dompetsync_main';
  static const _channelName = 'DompetSync';
  static const _importId = 1001;
  static const _reminderId = 2001;
  static const _budgetBaseId = 3000;
  static const _kReminder = 'daily_reminder_enabled';

  final reminderEnabled = false.obs;

  Future<NotificationService> init() async {
    try {
      const android = AndroidInitializationSettings('@mipmap/ic_launcher');
      await _plugin.initialize(
        settings: const InitializationSettings(android: android),
      );
    } catch (e) {
      debugPrint('[Notification] gagal inisialisasi: $e');
    }
    reminderEnabled.value = _storage.getBool(_kReminder) ?? false;
    return this;
  }

  NotificationDetails get _details => const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: 'Transaksi baru, anggaran, dan pengingat',
          importance: Importance.high,
          priority: Priority.high,
        ),
      );

  Future<bool> requestPermission() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final granted = await android?.requestNotificationsPermission();
    return granted ?? true;
  }

  Future<void> showImportResult(int count, double total) async {
    await _safeShow(
      _importId,
      '$count transaksi baru tercatat',
      'Total ${Fmt.currency(total)} dari notifikasi BCA.',
    );
  }

  Future<void> showBudgetAlert({
    required int index,
    required String category,
    required double percent,
  }) async {
    final over = percent >= 1;
    await _safeShow(
      _budgetBaseId + index,
      over ? 'Anggaran $category terlampaui' : 'Anggaran $category hampir habis',
      over
          ? 'Pengeluaran sudah ${(percent * 100).round()}% dari batas bulan ini.'
          : 'Sudah terpakai ${(percent * 100).round()}%. Yuk lebih hemat.',
    );
  }

  Future<void> setDailyReminder(bool enabled) async {
    if (enabled) {
      final granted = await requestPermission();
      if (!granted) {
        reminderEnabled.value = false;
        return;
      }
      await _plugin.periodicallyShow(
        id: _reminderId,
        title: 'Sudah catat pengeluaran hari ini?',
        body: 'Transaksi BCA tercatat otomatis, tapi jajan tunai perlu kamu catat sendiri.',
        repeatInterval: RepeatInterval.daily,
        notificationDetails: _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } else {
      await _plugin.cancel(id: _reminderId);
    }
    reminderEnabled.value = enabled;
    await _storage.setBool(_kReminder, enabled);
  }

  Future<void> _safeShow(int id, String title, String body) async {
    try {
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: _details,
      );
    } catch (e) {
      debugPrint('[Notification] gagal menampilkan: $e');
    }
  }
}
