import 'package:amarislam/core/widgets/state_views.dart';
import 'package:flutter/material.dart';

/// Shown for features that are not built yet and for unknown links.
class ComingSoonScreen extends StatelessWidget {
  const ComingSoonScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: const EmptyView(message: 'This feature is coming soon'),
  );
}
