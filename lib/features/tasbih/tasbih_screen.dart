import 'dart:math' as math;

import 'package:amarislam/features/content/content_repository.dart';
import 'package:amarislam/features/tasbih/tasbih_controller.dart';
import 'package:amarislam/features/tasbih/tasbih_store.dart';
import 'package:amarislam/localization/locale_controller.dart';
import 'package:amarislam/theme/app_fonts.dart';
import 'package:amarislam/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class TasbihScreen extends StatelessWidget {
  const TasbihScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<TasbihController>();
    return Scaffold(
      appBar: AppBar(
        title: Text('digital_tasbih'.tr),
        actions: [
          IconButton(
            tooltip: 'undo'.tr,
            icon: const Icon(Icons.undo_rounded),
            onPressed: controller.undo,
          ),
          IconButton(
            tooltip: 'reset'.tr,
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => _showResetDialog(context, controller),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          children: [
            _ZikirBar(controller: controller),
            _buildTargets(controller),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: _buildRing(context, controller),
            ),
            _GoalBar(controller: controller),
            const SizedBox(height: 16),
            _buildTapButton(context, controller),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildTargets(TasbihController controller) => Obx(
    () => Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final t in TasbihStore.presets)
          ChoiceChip(
            showCheckmark: false,
            label: Text(l10n.number(t)),
            selected: controller.target.value == t,
            onSelected: (_) => controller.setTarget(t),
          ),
        ActionChip(
          avatar: const Icon(Icons.tune_rounded, size: 18),
          label: Text('custom'.tr),
          onPressed: () => _customTarget(Get.context!, controller),
        ),
      ],
    ),
  );

  Widget _buildRing(BuildContext context, TasbihController controller) {
    final colors = context.colors;
    return Obx(() {
      final progress = controller.count.value / controller.target.value;
      return SizedBox.square(
        dimension: 220,
        child: Stack(
          alignment: Alignment.center,
          children: [
            SizedBox.square(
              dimension: 220,
              child: CircularProgressIndicator(
                value: progress.clamp(0.0, 1.0),
                strokeWidth: 12,
                backgroundColor: colors.surfaceContainerHighest,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(28),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'lap'.trParams({'n': l10n.number(controller.laps.value)}),
                      style: TextStyle(color: colors.onSurfaceVariant),
                    ),
                    Text(
                      l10n.number(controller.count.value),
                      style: TextStyle(
                        fontSize: 64,
                        fontWeight: FontWeight.bold,
                        color: colors.primary,
                      ),
                    ),
                    Text(
                      'target'.trParams({
                        'n': l10n.number(controller.target.value),
                      }),
                      style: TextStyle(color: colors.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildTapButton(BuildContext context, TasbihController controller) {
    final colors = context.colors;
    return Semantics(
      button: true,
      label: 'tap'.tr,
      child: Material(
        color: colors.primary,
        shape: const CircleBorder(),
        elevation: 6,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: controller.increment,
          child: SizedBox.square(
            dimension: 160,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.touch_app_rounded,
                      color: colors.onPrimary,
                      size: 44,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'tap'.tr,
                      style: TextStyle(
                        color: colors.onPrimary,
                        fontSize: 18,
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

  Future<void> _customTarget(
    BuildContext context,
    TasbihController controller,
  ) async {
    final field = TextEditingController(text: '${controller.target.value}');
    final value = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('custom_target'.tr),
        content: TextField(
          controller: field,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: 'target_count'.tr),
          onSubmitted: (v) => Navigator.pop(context, int.tryParse(v)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('cancel'.tr),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, int.tryParse(field.text)),
            child: Text('ok'.tr),
          ),
        ],
      ),
    );
    field.dispose();
    if (value != null && value > 0) controller.setTarget(value);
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

/// Shows the chosen phrase and opens a picker from the Phase 4 Zikir library.
class _ZikirBar extends StatelessWidget {
  const _ZikirBar({required this.controller});

  final TasbihController controller;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    child: Obx(() {
      final id = controller.zikirId.value;
      return Card(
        child: ListTile(
          leading: const Icon(Icons.spa_rounded),
          title: FutureBuilder<ContentItem?>(
            future: _phrase(id),
            builder: (context, snapshot) {
              final item = snapshot.data;
              if (id == null || item == null) return Text('free_count'.tr);
              return Text(
                item.arabic ?? pick(item.title, l10n.language.value.name),
                style: const TextStyle(
                  fontFamily: AppFonts.quran,
                  fontSize: 20,
                ),
                textDirection: TextDirection.rtl,
              );
            },
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => _pick(context),
        ),
      );
    }),
  );

  Future<ContentItem?> _phrase(String? id) async {
    if (id == null) return null;
    final module = await Get.find<ContentRepository>().module('zikir');
    return module.items.firstWhereOrNull((i) => i.id == id);
  }

  Future<void> _pick(BuildContext context) async {
    final module = await Get.find<ContentRepository>().module('zikir');
    if (!context.mounted) return;
    // '' is the explicit "free count" choice; a dismissal returns null.
    final id = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => ListView(
        children: [
          ListTile(
            title: Text('free_count'.tr),
            onTap: () => Navigator.pop(context, ''),
          ),
          for (final item in module.items)
            ListTile(
              title: Text(pick(item.title, l10n.language.value.name)),
              subtitle: item.arabic == null
                  ? null
                  : Text(
                      item.arabic!,
                      style: const TextStyle(fontFamily: AppFonts.quran),
                      textDirection: TextDirection.rtl,
                    ),
              onTap: () => Navigator.pop(context, item.id),
            ),
        ],
      ),
    );
    if (id != null) controller.setZikir(id.isEmpty ? null : id);
  }
}

/// Today's finished laps against an optional daily goal.
class _GoalBar extends StatelessWidget {
  const _GoalBar({required this.controller});

  final TasbihController controller;

  @override
  Widget build(BuildContext context) => Obx(() {
    final goal = controller.dailyGoal.value;
    final done = controller.todayLaps.value;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(
            child: Text(
              goal == 0
                  ? 'today_laps'.trParams({'n': l10n.number(done)})
                  : 'goal_progress'.trParams({
                      'done': l10n.number(done),
                      'goal': l10n.number(goal),
                    }),
              style: TextStyle(color: context.colors.onSurfaceVariant),
            ),
          ),
          TextButton(
            onPressed: () => _setGoal(context),
            child: Text('daily_goal'.tr),
          ),
        ],
      ),
    );
  });

  Future<void> _setGoal(BuildContext context) async {
    final field = TextEditingController(
      text: controller.dailyGoal.value == 0
          ? ''
          : '${controller.dailyGoal.value}',
    );
    final value = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('daily_goal'.tr),
        content: TextField(
          controller: field,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: 'goal_laps'.tr),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('cancel'.tr),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(context, int.tryParse(field.text) ?? 0),
            child: Text('ok'.tr),
          ),
        ],
      ),
    );
    field.dispose();
    if (value != null) controller.setDailyGoal(math.max(0, value));
  }
}
