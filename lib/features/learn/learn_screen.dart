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
        for (final (module, icon) in const [
          ('salah', Icons.mosque_rounded),
          ('wudu', Icons.water_drop_rounded),
          ('ghusl', Icons.shower_rounded),
          ('hajj', Icons.flight_rounded),
          ('manners', Icons.handshake_rounded),
          ('quotes', Icons.format_quote_rounded),
          ('zikir', Icons.spa_rounded),
          ('duas', Icons.volunteer_activism_rounded),
          ('kalimas', Icons.format_quote_rounded),
          ('names', Icons.auto_awesome_rounded),
        ])
          ListTile(
            leading: Icon(icon),
            title: Text('module_$module'.tr),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Get.toNamed(Routes.contentPath(module)),
          ),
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
        ListTile(
          leading: const Icon(Icons.abc_rounded),
          title: Text('letters_title'.tr),
          subtitle: Text('letters_sub'.tr),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Get.toNamed(Routes.letters),
        ),
        ListTile(
          leading: const Icon(Icons.quiz_rounded),
          title: Text('quiz_title'.tr),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Get.toNamed(Routes.quiz),
        ),
      ],
    ),
  );
}
