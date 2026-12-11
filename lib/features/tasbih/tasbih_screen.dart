import 'package:amarislam/features/tasbih/tasbih_controller.dart';
import 'package:amarislam/localization/locale_controller.dart';
import 'package:amarislam/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class TasbihScreen extends StatelessWidget {
  const TasbihScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final TasbihController controller = Get.put(TasbihController());

    return Scaffold(
      appBar: AppBar(
        title: Text('digital_tasbih'.tr),
        actions: [
          IconButton(
            tooltip: 'reset'.tr,
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => _showResetDialog(context, controller),
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: constraints.maxWidth,
              minHeight: constraints.maxHeight,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildTargetSelector(controller),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: _buildCounterDisplay(context, controller),
                  ),
                  _buildTapArea(context, controller),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTargetSelector(TasbihController controller) {
    return Obx(
      () => Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final target in const [33, 99, 100, 1000])
            ChoiceChip(
              showCheckmark: false,
              label: Text(l10n.number(target)),
              selected: controller.targetCount.value == target,
              onSelected: (_) => controller.setTarget(target),
            ),
        ],
      ),
    );
  }

  Widget _buildCounterDisplay(
    BuildContext context,
    TasbihController controller,
  ) {
    final muted = TextStyle(
      fontSize: 18,
      color: context.colors.onSurfaceVariant,
    );
    return Column(
      children: [
        Obx(
          () => Text(
            'lap'.trParams({'n': l10n.number(controller.lapCount.value)}),
            style: muted,
          ),
        ),
        const SizedBox(height: 10),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 20),
            child: Obx(
              () => Text(
                l10n.number(controller.count.value.toString().padLeft(2, '0')),
                style: TextStyle(
                  fontSize: 72,
                  fontWeight: FontWeight.bold,
                  color: context.colors.primary,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Obx(
          () => Text(
            'target'.trParams({'n': l10n.number(controller.targetCount.value)}),
            style: muted,
          ),
        ),
      ],
    );
  }

  Widget _buildTapArea(BuildContext context, TasbihController controller) {
    final colors = context.colors;
    return Semantics(
      button: true,
      child: Material(
        color: colors.primary,
        shape: const CircleBorder(),
        elevation: 6,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: controller.increment,
          child: SizedBox.square(
            dimension: 200,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  children: [
                    Icon(
                      Icons.touch_app_rounded,
                      color: colors.onPrimary,
                      size: 50,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'tap'.tr,
                      style: TextStyle(
                        color: colors.onPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showResetDialog(BuildContext context, TasbihController controller) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text('reset_title'.tr),
        content: Text('reset_message'.tr),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('cancel'.tr),
          ),
          FilledButton(
            onPressed: () {
              controller.reset();
              Navigator.pop(context);
            },
            style: FilledButton.styleFrom(
              backgroundColor: context.colors.error,
              foregroundColor: context.colors.onError,
            ),
            child: Text('reset'.tr),
          ),
        ],
      ),
    );
  }
}
