import 'package:amarislam/features/games/letter.dart';
import 'package:amarislam/features/games/letters_controller.dart';
import 'package:amarislam/localization/locale_controller.dart';
import 'package:amarislam/theme/app_fonts.dart';
import 'package:amarislam/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Multiple-choice quiz. Every answer is a tap; nothing must be dragged.
class LetterQuizScreen extends StatelessWidget {
  const LetterQuizScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<LettersController>();
    return Scaffold(
      appBar: AppBar(title: Text('letters_quiz'.tr)),
      body: SafeArea(
        child: Obx(() {
          final question = controller.question.value;
          if (question == null) {
            return _Summary(controller: controller);
          }
          final chosen = controller.answered.value;
          final askGlyph = question.mode == QuizMode.glyphToName;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text(
                      'score'.trParams({
                        'n': l10n.number(controller.roundScore.value),
                        'total': l10n.number(controller.roundTotal.value),
                      }),
                      style: TextStyle(color: context.colors.onSurfaceVariant),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      askGlyph ? 'which_name'.tr : 'which_letter'.tr,
                      style: Theme.of(context).textTheme.titleMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    _Prompt(question: question),
                  ],
                ),
              ),
              Expanded(
                child: GridView.count(
                  padding: const EdgeInsets.all(16),
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 2.2,
                  children: [
                    for (final option in question.options)
                      _OptionButton(
                        label: askGlyph
                            ? option.nameIn(l10n.language.value.name)
                            : option.glyph,
                        isGlyph: !askGlyph,
                        state: _stateFor(question, chosen, option),
                        onTap: chosen != null
                            ? null
                            : () => controller.choose(option),
                      ),
                  ],
                ),
              ),
              if (chosen != null)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: controller.advance,
                      child: Text(
                        controller.roundOver ? 'finish'.tr : 'next'.tr,
                      ),
                    ),
                  ),
                ),
            ],
          );
        }),
      ),
    );
  }

  _OptionState _stateFor(
    Question question,
    ArabicLetter? chosen,
    ArabicLetter option,
  ) {
    if (chosen == null) return _OptionState.idle;
    if (option.id == question.answer.id) return _OptionState.right;
    if (option.id == chosen.id) return _OptionState.wrong;
    return _OptionState.idle;
  }
}

class _Prompt extends StatelessWidget {
  const _Prompt({required this.question});

  final Question question;

  @override
  Widget build(BuildContext context) {
    final askGlyph = question.mode == QuizMode.glyphToName;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
      decoration: BoxDecoration(
        color: context.colors.primaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        askGlyph
            ? question.answer.glyph
            : question.answer.nameIn(l10n.language.value.name),
        textDirection: askGlyph ? TextDirection.rtl : null,
        style: TextStyle(
          fontFamily: askGlyph ? AppFonts.quran : null,
          fontSize: askGlyph ? 80 : 32,
          fontWeight: FontWeight.bold,
          color: context.colors.onPrimaryContainer,
        ),
      ),
    );
  }
}

enum _OptionState { idle, right, wrong }

class _OptionButton extends StatelessWidget {
  const _OptionButton({
    required this.label,
    required this.isGlyph,
    required this.state,
    required this.onTap,
  });

  final String label;
  final bool isGlyph;
  final _OptionState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final (bg, fg) = switch (state) {
      _OptionState.right => (
        colors.tertiaryContainer,
        colors.onTertiaryContainer,
      ),
      _OptionState.wrong => (colors.errorContainer, colors.onErrorContainer),
      _OptionState.idle => (colors.surfaceContainerHighest, colors.onSurface),
    };
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Center(
          child: Text(
            label,
            textDirection: isGlyph ? TextDirection.rtl : null,
            style: TextStyle(
              fontFamily: isGlyph ? AppFonts.quran : null,
              fontSize: isGlyph ? 44 : 20,
              color: fg,
            ),
          ),
        ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.controller});

  final LettersController controller;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.emoji_events_rounded,
            size: 72,
            color: context.colors.primary,
          ),
          const SizedBox(height: 16),
          Text(
            'round_done'.tr,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(
            'score'.trParams({
              'n': l10n.number(controller.roundScore.value),
              'total': l10n.number(controller.roundTotal.value),
            }),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () => Get.back<void>(),
            child: Text('done'.tr),
          ),
        ],
      ),
    ),
  );
}
