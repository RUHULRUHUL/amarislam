import 'package:amarislam/app/routes.dart';
import 'package:amarislam/features/games/letter.dart';
import 'package:amarislam/features/games/letters_controller.dart';
import 'package:amarislam/localization/locale_controller.dart';
import 'package:amarislam/theme/app_fonts.dart';
import 'package:amarislam/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Learn the Arabic alphabet: a letter grid plus a daily and a practice quiz.
class LettersScreen extends StatelessWidget {
  const LettersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<LettersController>();
    return Scaffold(
      appBar: AppBar(
        title: Text('letters_title'.tr),
        actions: [
          IconButton(
            tooltip: 'reset'.tr,
            icon: const Icon(Icons.restart_alt_rounded),
            onPressed: () => _confirmReset(context, controller),
          ),
        ],
      ),
      body: Obx(() {
        if (controller.letters.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _ProgressCard(controller: controller),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () {
                      controller.startPractice();
                      Get.toNamed(Routes.lettersQuiz);
                    },
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: Text('practice'.tr),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: controller.dailyDoneToday
                        ? null
                        : () {
                            controller.startDaily();
                            Get.toNamed(Routes.lettersQuiz);
                          },
                    icon: const Icon(Icons.today_rounded),
                    label: Text(
                      controller.dailyDoneToday
                          ? 'daily_done'.tr
                          : 'daily_challenge'.tr,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              'all_letters'.tr,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
              ),
              itemCount: controller.letters.length,
              itemBuilder: (context, i) =>
                  _LetterTile(letter: controller.letters[i]),
            ),
          ],
        );
      }),
    );
  }

  Future<void> _confirmReset(
    BuildContext context,
    LettersController controller,
  ) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('reset_progress'.tr),
        content: Text('reset_progress_q'.tr),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('cancel'.tr),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('reset'.tr),
          ),
        ],
      ),
    );
    if (yes ?? false) await controller.resetProgress();
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({required this.controller});

  final LettersController controller;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _stat(
            context,
            'points'.tr,
            l10n.number(controller.points.value),
            Icons.star_rounded,
          ),
          _stat(
            context,
            'learned'.tr,
            '${l10n.number(controller.masteredCount.value)} / '
            '${l10n.number(controller.letters.length)}',
            Icons.verified_rounded,
          ),
        ],
      ),
    ),
  );

  Widget _stat(BuildContext context, String label, String value, IconData i) =>
      Column(
        children: [
          Icon(i, color: context.colors.primary),
          const SizedBox(height: 6),
          Text(value, style: Theme.of(context).textTheme.titleLarge),
          Text(label, style: TextStyle(color: context.colors.onSurfaceVariant)),
        ],
      );
}

class _LetterTile extends StatelessWidget {
  const _LetterTile({required this.letter});

  final ArabicLetter letter;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: InkWell(
      onTap: () => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (context) => _LetterSheet(letter: letter),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            letter.glyph,
            style: const TextStyle(fontFamily: AppFonts.quran, fontSize: 36),
            textDirection: TextDirection.rtl,
          ),
          const SizedBox(height: 4),
          Text(
            letter.nameIn(l10n.language.value.name),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    ),
  );
}

class _LetterSheet extends StatelessWidget {
  const _LetterSheet({required this.letter});

  final ArabicLetter letter;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          letter.glyph,
          style: const TextStyle(fontFamily: AppFonts.quran, fontSize: 96),
          textDirection: TextDirection.rtl,
        ),
        const SizedBox(height: 12),
        Text(
          letter.nameIn(l10n.language.value.name),
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        Text(
          letter.translit,
          style: TextStyle(color: context.colors.onSurfaceVariant),
        ),
      ],
    ),
  );
}
