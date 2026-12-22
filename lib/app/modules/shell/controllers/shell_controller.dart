import 'package:get/get.dart';

/// Mengatur tab bawah (bottom navigation) pada halaman utama.
class ShellController extends GetxController {
  static const homeTab = 0;
  static const profileTab = 1;

  final currentIndex = homeTab.obs;

  void changeTab(int index) => currentIndex.value = index;
}
