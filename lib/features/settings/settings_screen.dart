import 'dart:io';
import 'package:amarislam/theme/app_color.dart';
import 'package:amarislam/features/settings/settings_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String? imagePath;

  @override
  Widget build(BuildContext context) {
    final SettingsController controller = Get.put(SettingsController());

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Colors.black,
          ),
          onPressed: () => Get.back(),
        ),
        title: const Text(
          "Settings",
          style: TextStyle(
            color: AppColor.textBlack,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: Obx(
        () => ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          children: [
            // --- User Profile Section ---
            _buildProfileCard(),
            const SizedBox(height: 25),

            // --- General Settings ---
            _buildSectionHeader("General Settings"),
            _buildSettingsCard([
              _buildSettingsTile(
                Icons.language_rounded,
                "App Language",
                subtitle: controller.selectedLanguage.value,
                onTap: () => _showLanguageDialog(context, controller),
              ),
              _buildSettingsTile(
                Icons.dark_mode_outlined,
                "Dark Mode",
                trailing: Switch(
                  value: controller.isDarkMode.value,
                  activeThumbColor: AppColor.primary,
                  onChanged: (v) => controller.toggleTheme(v),
                ),
              ),
              _buildSettingsTile(
                Icons.notifications_active_outlined,
                "Notifications",
                trailing: Switch(
                  value: controller.isNotificationOn.value,
                  activeThumbColor: AppColor.primary,
                  onChanged: (v) => controller.toggleNotification(v),
                ),
                onTap: () => controller.toggleNotification(
                  !controller.isNotificationOn.value,
                ),
              ),
            ]),

            const SizedBox(height: 20),

            // --- Islamic Features ---
            _buildSectionHeader("Islamic Features"),
            _buildSettingsCard([
              _buildSettingsTile(
                Icons.access_time_rounded,
                "Prayer Times calculation",
                onTap: () {
                  Get.snackbar(
                    "Info",
                    "Prayer calculation settings coming soon!",
                    snackPosition: SnackPosition.BOTTOM,
                  );
                },
              ),
              _buildSettingsTile(
                Icons.menu_book_rounded,
                "Quran Translation",
                onTap: () {
                  Get.snackbar(
                    "Info",
                    "Translation settings coming soon!",
                    snackPosition: SnackPosition.BOTTOM,
                  );
                },
              ),
              _buildSettingsTile(
                Icons.compass_calibration_rounded,
                "Qibla Settings",
                onTap: () {
                  Get.snackbar(
                    "Info",
                    "Qibla calibration coming soon!",
                    snackPosition: SnackPosition.BOTTOM,
                  );
                },
              ),
            ]),

            const SizedBox(height: 20),

            // --- App Support & About ---
            _buildSectionHeader("Support & Others"),
            _buildSettingsCard([
              _buildSettingsTile(
                Icons.star_border_rounded,
                "Rate Our App",
                onTap: () => controller.rateApp(),
              ),
              _buildSettingsTile(
                Icons.share_outlined,
                "Invite Friends",
                onTap: () => controller.shareApp(),
              ),
              _buildSettingsTile(
                Icons.policy_outlined,
                "Privacy Policy",
                onTap: () => controller.openPrivacyPolicy(),
              ),
              _buildSettingsTile(
                Icons.info_outline_rounded,
                "App Version",
                subtitle: "1.0.1",
                showArrow: false,
              ),
            ]),

            const SizedBox(height: 30),

            Text(
              "Made with ❤️ for Ummah",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  void _showLanguageDialog(
    BuildContext context,
    SettingsController controller,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Select Language"),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text("English"),
              onTap: () {
                controller.changeLanguage("English");
                Get.back();
              },
            ),
            ListTile(
              title: const Text("Bangla"),
              onTap: () {
                controller.changeLanguage("Bangla");
                Get.back();
              },
            ),
          ],
        ),
      ),
    );
  }

  // Profile Header Card
  Widget _buildProfileCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Stack(
            children: [
              CircleAvatar(
                radius: 35,
                backgroundColor: AppColor.primary.withValues(alpha: 0.1),
                backgroundImage: imagePath != null
                    ? FileImage(File(imagePath!))
                    : null,
                child: imagePath == null
                    ? const Icon(
                        Icons.person,
                        size: 40,
                        color: AppColor.primary,
                      )
                    : null,
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: InkWell(
                  onTap: () {
                    Get.snackbar(
                      "Profile",
                      "Profile editing coming soon!",
                      snackPosition: SnackPosition.BOTTOM,
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: AppColor.primary,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.edit,
                      size: 12,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  "Ruhul Amin",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColor.textBlack,
                  ),
                ),
                Text(
                  "ruhul@example.com",
                  style: TextStyle(fontSize: 14, color: Colors.grey),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Section Header Text
  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 8, bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: AppColor.black33,
        ),
      ),
    );
  }

  // Settings Card Container
  Widget _buildSettingsCard(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(children: children),
    );
  }

  // Reusable Settings Tile
  Widget _buildSettingsTile(
    IconData icon,
    String title, {
    String? subtitle,
    Widget? trailing,
    VoidCallback? onTap,
    bool showArrow = true,
  }) {
    return ListTile(
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppColor.primary.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: AppColor.primary, size: 22),
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w500,
          color: AppColor.textBlack,
        ),
      ),
      subtitle: subtitle != null
          ? Text(
              subtitle,
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            )
          : null,
      trailing:
          trailing ??
          (showArrow
              ? const Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 14,
                  color: Colors.grey,
                )
              : null),
    );
  }
}
