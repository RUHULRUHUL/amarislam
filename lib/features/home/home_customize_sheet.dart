import 'package:amarislam/features/home/home_layout.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Lets the user show, hide and reorder the Home cards.
Future<void> showHomeCustomize(BuildContext context, HomeLayout layout) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.8,
        builder: (context, scroll) => _Body(layout: layout, scroll: scroll),
      ),
    );

class _Body extends StatelessWidget {
  const _Body({required this.layout, required this.scroll});

  final HomeLayout layout;
  final ScrollController scroll;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      ListTile(
        title: Text(
          'home_customize'.tr,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        subtitle: Text('home_customize_hint'.tr),
        trailing: TextButton(onPressed: layout.reset, child: Text('reset'.tr)),
      ),
      Expanded(
        child: Obx(
          () => ReorderableListView(
            scrollController: scroll,
            onReorder: layout.move,
            buildDefaultDragHandles: false,
            children: [
              for (final (index, card) in layout.order.indexed)
                SwitchListTile(
                  key: ValueKey(card),
                  secondary: ReorderableDragStartListener(
                    index: index,
                    child: const Icon(Icons.drag_handle),
                  ),
                  title: Text('home_card_${card.name}'.tr),
                  value: !layout.hidden.contains(card),
                  onChanged: (v) => layout.setVisible(card, v),
                ),
            ],
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.all(12),
        child: FilledButton(
          onPressed: () => Navigator.pop(context),
          child: Text('done'.tr),
        ),
      ),
    ],
  );
}
