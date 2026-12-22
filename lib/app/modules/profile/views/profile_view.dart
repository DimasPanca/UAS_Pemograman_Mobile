import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/config/env.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/user_avatar.dart';
import '../controllers/profile_controller.dart';
import 'settings_widgets.dart';

class ProfileView extends GetView<ProfileController> {
  const ProfileView({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        children: [
          Text(
            'Profil',
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 16),
          _ProfileHeader(controller: controller),
          const SizedBox(height: 24),
          SettingsSection(
            title: 'Akun',
            children: [
              SettingsTile(
                icon: Icons.badge_outlined,
                color: AppColors.primary,
                title: 'Ubah nama',
                subtitle: 'Nama yang tampil di beranda',
                onTap: controller.editName,
              ),
            ],
          ),
          const SizedBox(height: 16),
          SettingsSection(
            title: 'Data',
            children: [
              Obx(
                () => SettingsTile(
                  icon: Icons.mark_email_read_rounded,
                  color: AppColors.expense,
                  title: 'Sinkronisasi Gmail BCA',
                  subtitle: controller.gmail.isConnected
                      ? 'Terhubung: ${controller.gmail.connectedEmail.value}'
                      : 'Belum terhubung',
                  onTap: controller.openGmailSync,
                ),
              ),
              SettingsTile(
                icon: Icons.category_rounded,
                color: AppColors.violet,
                title: 'Kategori dan anggaran',
                subtitle: 'Atur kategori dan batas belanja bulanan',
                onTap: controller.openCategories,
              ),
              Obx(
                () => SettingsTile(
                  icon: Icons.notifications_active_rounded,
                  color: AppColors.warning,
                  title: 'Pengingat harian',
                  subtitle: 'Ingatkan untuk mencatat transaksi tunai',
                  trailing: Switch(
                    value: controller.reminderEnabled.value,
                    onChanged: controller.toggleReminder,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SettingsSection(
            title: 'Tampilan',
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Tema aplikasi',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 12),
                    Obx(
                      () => SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<ThemeMode>(
                          showSelectedIcon: false,
                          segments: const [
                            ButtonSegment(
                              value: ThemeMode.system,
                              icon: Icon(Icons.brightness_auto_rounded),
                              label: Text('Sistem'),
                            ),
                            ButtonSegment(
                              value: ThemeMode.light,
                              icon: Icon(Icons.light_mode_rounded),
                              label: Text('Terang'),
                            ),
                            ButtonSegment(
                              value: ThemeMode.dark,
                              icon: Icon(Icons.dark_mode_rounded),
                              label: Text('Gelap'),
                            ),
                          ],
                          selected: {controller.themeMode.value},
                          onSelectionChanged: (value) =>
                              controller.changeTheme(value.first),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SettingsSection(
            title: 'Lainnya',
            children: [
              SettingsTile(
                icon: Icons.info_outline_rounded,
                color: AppColors.secondary,
                title: 'Tentang aplikasi',
                subtitle: '${Env.appName} versi ${Env.appVersion}',
                onTap: () => showAboutDialog(
                  context: context,
                  applicationName: Env.appName,
                  applicationVersion: Env.appVersion,
                  applicationLegalese:
                      'Tugas akhir Pemrograman Mobile. Pencatat keuangan pribadi dengan impor otomatis notifikasi BCA.',
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),
          Obx(
            () => OutlinedButton.icon(
              onPressed: controller.isSigningOut.value
                  ? null
                  : controller.confirmLogout,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.expense,
                side: const BorderSide(color: AppColors.expense),
              ),
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Keluar'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.controller});

  final ProfileController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      // Membaca user.value agar header ikut diperbarui saat nama berubah.
      controller.auth.user.value;
      final auth = controller.auth;
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: AppColors.heroGradient,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          children: [
            UserAvatar(
              name: auth.displayName,
              imageUrl: auth.avatarUrl,
              radius: 30,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    auth.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    auth.email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      auth.isGoogleAccount ? 'Akun Google' : 'Akun email',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }
}
