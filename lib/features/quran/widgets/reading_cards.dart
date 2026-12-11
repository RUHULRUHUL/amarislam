import 'package:amarislam/features/quran/reading_store.dart';
import 'package:amarislam/localization/locale_controller.dart';
import 'package:amarislam/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class LastReadCard extends StatelessWidget {
  const LastReadCard({
    super.key,
    required this.surahName,
    required this.ayah,
    required this.onContinue,
  });

  final String surahName;
  final int ayah;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Icon(Icons.menu_book, color: colors.onPrimaryContainer, size: 30),
          const SizedBox(width: 12),
          Expanded(
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'last_read'.tr,
                      style: TextStyle(color: colors.onPrimaryContainer),
                    ),
                    Text(
                      'surah_ayah'.trParams({
                        'surah': surahName,
                        'ayah': l10n.number(ayah),
                      }),
                      style: TextStyle(
                        color: colors.onPrimaryContainer,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                FilledButton(
                  onPressed: onContinue,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(48, 48),
                  ),
                  child: Text('continue'.tr),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Verses read today against the optional daily goal. Tap to set the goal.
class DailyGoalCard extends StatelessWidget {
  const DailyGoalCard({super.key, required this.store});

  final ReadingStore store;

  static const goals = [0, 5, 10, 20, 50, 100];

  Future<void> _choose(BuildContext context) async {
    final picked = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text('daily_goal'.tr),
        children: [
          for (final goal in goals)
            ListTile(
              title: Text(
                goal == 0
                    ? 'goal_off'.tr
                    : 'verses'.trParams({'count': l10n.number(goal)}),
              ),
              selected: store.dailyGoal == goal,
              trailing: store.dailyGoal == goal
                  ? const Icon(Icons.check)
                  : null,
              onTap: () => Navigator.pop(context, goal),
            ),
        ],
      ),
    );
    if (picked != null) await store.setDailyGoal(picked);
  }

  @override
  Widget build(BuildContext context) {
    final read = store.readToday;
    final goal = store.dailyGoal;
    final values = {'read': l10n.number(read), 'goal': l10n.number(goal)};
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Card(
        child: ListTile(
          leading: Icon(
            goal > 0 && read >= goal
                ? Icons.check_circle_rounded
                : Icons.flag_outlined,
            color: context.colors.primary,
          ),
          title: Text(
            goal == 0
                ? 'read_today'.trParams(values)
                : 'goal_progress'.trParams(values),
          ),
          subtitle: goal == 0
              ? Text('set_goal'.tr)
              : Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: LinearProgressIndicator(
                    value: (read / goal).clamp(0, 1),
                    semanticsLabel: 'daily_goal'.tr,
                  ),
                ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => _choose(context),
        ),
      ),
    );
  }
}
