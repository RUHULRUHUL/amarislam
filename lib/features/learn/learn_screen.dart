import 'package:amarislam/app/routes.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class LearnScreen extends StatelessWidget {
  const LearnScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('tab_learn'.tr)),
    body: ListView(
      children: [
        ListTile(
          leading: const Icon(Icons.auto_stories_rounded),
          title: Text('hadith'.tr),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Get.toNamed(Routes.hadithScreen),
        ),
        ListTile(
          leading: const Icon(Icons.radio_button_checked),
          title: Text('digital_tasbih'.tr),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Get.toNamed(Routes.tasbihScreen),
        ),
      ],
    ),
  );
}
