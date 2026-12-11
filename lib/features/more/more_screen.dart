import 'package:amarislam/app/routes.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('More'), centerTitle: true),
    body: ListView(
      children: [
        ListTile(
          leading: const Icon(Icons.explore_rounded),
          title: const Text('Qibla'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Get.toNamed(Routes.qiblaScreen),
        ),
        ListTile(
          leading: const Icon(Icons.settings),
          title: const Text('Settings'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Get.toNamed(Routes.settingScreen),
        ),
      ],
    ),
  );
}
