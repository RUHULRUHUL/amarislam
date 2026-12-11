import 'package:amarislam/core/widgets/state_views.dart';
import 'package:flutter/material.dart';

/// Videos arrive in Phase 9.
class ExploreScreen extends StatelessWidget {
  const ExploreScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Explore'), centerTitle: true),
    body: const EmptyView(message: 'Videos are coming soon'),
  );
}
