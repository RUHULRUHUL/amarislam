import 'dart:io';

import 'package:amarislam/features/profile/profile_controller.dart';
import 'package:amarislam/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _pickImage(BuildContext context) async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (picked == null) return;

    final directory = await getApplicationDocumentsDirectory();
    // A new name each time, so the old picture is not served from cache.
    final saved = await File(picked.path).copy(
      '${directory.path}/profile_image_${DateTime.now().millisecondsSinceEpoch}.jpg',
    );
    await Get.find<ProfileController>().saveImage(saved.path);
    if (!context.mounted) return;

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('image_saved'.tr)));
    Get.back();
  }

  @override
  Widget build(BuildContext context) {
    final profile = Get.find<ProfileController>();
    return Scaffold(
      appBar: AppBar(),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Text(
                'profile_image_title'.tr,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),
              Obx(() {
                final path = profile.imagePath.value;
                return CircleAvatar(
                  radius: 65,
                  backgroundColor: context.colors.surfaceContainerHighest,
                  backgroundImage: path == null ? null : FileImage(File(path)),
                  child: path == null
                      ? const Icon(Icons.person_2_rounded, size: 70)
                      : null,
                );
              }),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: () => _pickImage(context),
                icon: const Icon(Icons.photo_library),
                label: Text('choose_image'.tr),
              ),
              TextButton(onPressed: Get.back, child: Text('skip'.tr)),
            ],
          ),
        ),
      ),
    );
  }
}
