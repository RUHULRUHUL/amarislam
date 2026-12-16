import 'package:amarislam/core/constants/app_info.dart';
import 'package:amarislam/storage/preferences.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

/// Text size, reading and accessibility options, persisted in Hive.
class SettingsController extends GetxController {
  SettingsController(this._prefs);

  final Preferences _prefs;

  late final textScale = _prefs.textScale.obs;
  late final hijriOffset = _prefs.hijriOffset.obs;
  late final arabicScale = _prefs.arabicScale.obs;
  late final showBangla = _prefs.showBangla.obs;
  late final showEnglish = _prefs.showEnglish.obs;
  late final boldText = _prefs.boldText.obs;
  late final reduceMotion = _prefs.reduceMotion.obs;

  late final lineSpacing = _prefs.lineSpacing.obs;
  late final keepAudio = _prefs.keepAudio.obs;
  late final audioCacheMb = _prefs.audioCacheMb.obs;

  Future<void> setLineSpacing(double v) async {
    lineSpacing.value = v;
    await _prefs.setLineSpacing(v);
  }

  Future<void> setKeepAudio(bool v) async {
    keepAudio.value = v;
    await _prefs.setKeepAudio(v);
  }

  Future<void> setAudioCacheMb(int v) async {
    audioCacheMb.value = v;
    await _prefs.setAudioCacheMb(v);
  }

  Future<void> setTextScale(double v) async {
    textScale.value = v;
    await _prefs.setTextScale(v);
  }

  Future<void> setHijriOffset(int v) async {
    hijriOffset.value = v;
    await _prefs.setHijriOffset(v);
  }

  Future<void> setArabicScale(double v) async {
    arabicScale.value = v;
    await _prefs.setArabicScale(v);
  }

  Future<void> setShowBangla(bool v) async {
    showBangla.value = v;
    await _prefs.setShowBangla(v);
  }

  Future<void> setShowEnglish(bool v) async {
    showEnglish.value = v;
    await _prefs.setShowEnglish(v);
  }

  Future<void> setBoldText(bool v) async {
    boldText.value = v;
    await _prefs.setBoldText(v);
  }

  Future<void> setReduceMotion(bool v) async {
    reduceMotion.value = v;
    await _prefs.setReduceMotion(v);
  }

  Future<void> shareApp() => SharePlus.instance.share(
    ShareParams(text: 'share_app_text'.trParams({'url': AppInfo.storeUrl})),
  );

  Future<void> rateApp() => _open(AppInfo.storeUrl);

  Future<void> openPrivacyPolicy() => _open(AppInfo.privacyPolicyUrl);

  Future<void> _open(String url) async {
    var opened = false;
    try {
      opened = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      // Reported to the user below.
    }
    if (!opened) {
      Get.snackbar(
        'error'.tr,
        'cannot_open_link'.tr,
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }
}
