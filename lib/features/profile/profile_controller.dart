import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The optional name and picture kept on this device.
class ProfileController extends GetxController {
  static const _nameKey = 'user_name';
  static const _imageKey = 'profile_image_path';

  final name = ''.obs;
  final imagePath = RxnString();

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    name.value = prefs.getString(_nameKey) ?? '';
    imagePath.value = prefs.getString(_imageKey);
  }

  Future<void> saveName(String value) async {
    name.value = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_nameKey, value);
  }

  Future<void> saveImage(String path) async {
    imagePath.value = path;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_imageKey, path);
  }
}
