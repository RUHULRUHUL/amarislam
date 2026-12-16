import 'package:amarislam/app/routes.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('tab_more'.tr)),
    body: ListView(
      children: [
        for (final (key, icon, route) in const [
          ('prayer_times', Icons.access_time_rounded, Routes.prayer),
          ('cat_calendar', Icons.calendar_month_rounded, Routes.calendar),
          ('cat_ramadan', Icons.dark_mode_rounded, Routes.ramadan),
        ])
          ListTile(
            leading: Icon(icon),
            title: Text(key.tr),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Get.toNamed(route),
          ),
        ListTile(
          leading: const Icon(Icons.explore_rounded),
          title: Text('cat_qibla'.tr),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Get.toNamed(Routes.qiblaScreen),
        ),
        ListTile(
          leading: const Icon(Icons.settings),
          title: Text('settings'.tr),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Get.toNamed(Routes.settingScreen),
        ),
      ],
    ),
  );
}
