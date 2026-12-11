import 'package:amarislam/core/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Videos arrive in Phase 9.
class ExploreScreen extends StatelessWidget {
  const ExploreScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('tab_explore'.tr)),
    body: EmptyView(message: 'videos_coming_soon'.tr),
  );
}
