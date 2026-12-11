import 'package:amarislam/app/routes.dart';
import 'package:amarislam/features/profile/profile_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class EnterNameScreen extends StatefulWidget {
  const EnterNameScreen({super.key});

  @override
  State<EnterNameScreen> createState() => _EnterNameScreenState();
}

class _EnterNameScreenState extends State<EnterNameScreen> {
  final ProfileController profile = Get.find<ProfileController>();
  late final nameController = TextEditingController(text: profile.name.value);

  Future<void> saveName() async {
    final name = nameController.text.trim();
    final messenger = ScaffoldMessenger.of(context);
    if (name.isEmpty) {
      messenger.showSnackBar(SnackBar(content: Text('name_required'.tr)));
      return;
    }
    await profile.saveName(name);
    if (!mounted) return;
    messenger.showSnackBar(SnackBar(content: Text('name_saved'.tr)));
    Get.offNamed(Routes.profileSetScreen);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'name_question'.tr,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: nameController,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: 'name_label'.tr,
                  hintText: 'name_hint'.tr,
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.person_outline),
                ),
              ),
              const SizedBox(height: 20),
              FilledButton(onPressed: saveName, child: Text('continue'.tr)),
              TextButton(
                onPressed: () => Get.offNamed(Routes.profileSetScreen),
                child: Text('skip'.tr),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    nameController.dispose();
    super.dispose();
  }
}
