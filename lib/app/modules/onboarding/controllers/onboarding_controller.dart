import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/services/storage_service.dart';
import '../../../routes/app_routes.dart';

class OnboardingItem {
  const OnboardingItem({
    required this.icon,
    required this.title,
    required this.description,
    required this.color,
  });

  final IconData icon;
  final String title;
  final String description;
  final Color color;
}

class OnboardingController extends GetxController {
  final _storage = Get.find<StorageService>();
  final pageController = PageController();
  final currentPage = 0.obs;

  final items = const <OnboardingItem>[
    OnboardingItem(
      icon: Icons.mark_email_read_rounded,
      title: 'Tercatat otomatis dari email BCA',
      description:
          'Setiap kali kamu transfer atau bayar QRIS lewat myBCA, email notifikasinya dibaca lalu dicatat sebagai pengeluaran.',
      color: Color(0xFF4F46E5),
    ),
    OnboardingItem(
      icon: Icons.insights_rounded,
      title: 'Lihat ke mana uangmu pergi',
      description:
          'Grafik per kategori, tren bulanan, sampai kalender pengeluaran membantu kamu memahami kebiasaan belanja.',
      color: Color(0xFF0EA5E9),
    ),
    OnboardingItem(
      icon: Icons.savings_rounded,
      title: 'Atur anggaran, tetap terkendali',
      description:
          'Pasang batas belanja per kategori dan dapatkan pengingat sebelum pengeluaran melewati batas.',
      color: Color(0xFF10B981),
    ),
  ];

  bool get isLast => currentPage.value == items.length - 1;

  void onPageChanged(int index) => currentPage.value = index;

  void next() {
    if (isLast) {
      finish();
      return;
    }
    pageController.nextPage(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> finish() async {
    await _storage.setOnboardingSeen();
    Get.offAllNamed(AppRoutes.login);
  }

  @override
  void onClose() {
    pageController.dispose();
    super.onClose();
  }
}
