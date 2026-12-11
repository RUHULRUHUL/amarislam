import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class SettingsController extends GetxController {
  var isDarkMode = false.obs;
  var isNotificationOn = true.obs;
  var selectedLanguage = 'English'.obs;

  @override
  void onInit() {
    super.onInit();
    loadSettings();
  }

  // থিম পরিবর্তন
  void toggleTheme(bool value) {
    isDarkMode.value = value;
    Get.changeThemeMode(value ? ThemeMode.dark : ThemeMode.light);
    saveSettings();
  }

  // নোটিফিকেশন টগল
  void toggleNotification(bool value) {
    isNotificationOn.value = value;
    saveSettings();
  }

  // ভাষা পরিবর্তন
  void changeLanguage(String lang) {
    selectedLanguage.value = lang;
    saveSettings();
  }

  // অ্যাপ শেয়ার ফাংশন
  void shareApp() {
    SharePlus.instance.share(
      ShareParams(
        text:
            'Download Amar Islam App for Prayer Times, Quran and more: https://play.google.com/store/apps/details?id=com.your.package',
      ),
    );
  }

  // রেট অ্যাপ (Play Store এ নিয়ে যাবে)
  void rateApp() async {
    final Uri url = Uri.parse(
      'https://play.google.com/store/apps/details?id=com.your.package',
    );
    try {
      if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
        Get.snackbar(
          "Error",
          "Could not launch Play Store",
          snackPosition: SnackPosition.BOTTOM,
        );
      }
    } catch (e) {
      Get.snackbar(
        "Error",
        "Something went wrong",
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  // Privacy Policy লিঙ্কে নিয়ে যাবে
  void openPrivacyPolicy() async {
    final Uri url = Uri.parse('https://yourwebsite.com/privacy-policy');
    try {
      if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
        Get.snackbar(
          "Error",
          "Could not open Privacy Policy",
          snackPosition: SnackPosition.BOTTOM,
        );
      }
    } catch (e) {
      Get.snackbar(
        "Error",
        "Something went wrong",
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  Future<void> saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isDarkMode', isDarkMode.value);
    await prefs.setBool('isNotificationOn', isNotificationOn.value);
    await prefs.setString('language', selectedLanguage.value);
  }

  Future<void> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    isDarkMode.value = prefs.getBool('isDarkMode') ?? false;
    isNotificationOn.value = prefs.getBool('isNotificationOn') ?? true;
    selectedLanguage.value = prefs.getString('language') ?? 'English';
  }
}
