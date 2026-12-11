import 'package:amarislam/features/quran/models/ayah_model.dart';
import 'package:amarislam/features/settings/settings_controller.dart';
import 'package:amarislam/localization/locale_controller.dart';
import 'package:amarislam/theme/app_fonts.dart';
import 'package:amarislam/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

enum AyahAction { share, copy, lastRead }

/// One verse: actions, Arabic, the chosen translations and their footnotes.
class AyahTile extends StatefulWidget {
  const AyahTile({
    super.key,
    required this.ayah,
    required this.isCurrent,
    required this.isPlaying,
    required this.isBookmarked,
    required this.onPlay,
    required this.onBookmark,
    required this.onAction,
  });

  final Ayah ayah;
  final bool isCurrent;
  final bool isPlaying;
  final bool isBookmarked;
  final VoidCallback onPlay;
  final VoidCallback onBookmark;
  final ValueChanged<AyahAction> onAction;

  @override
  State<AyahTile> createState() => _AyahTileState();
}

class _AyahTileState extends State<AyahTile> {
  bool _showNotes = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final settings = Get.find<SettingsController>();
    final ayah = widget.ayah;
    final playingThis = widget.isCurrent && widget.isPlaying;

    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 16),
      decoration: BoxDecoration(
        color: widget.isCurrent
            ? colors.primaryContainer.withValues(alpha: 0.4)
            : colors.surface,
        border: BorderDirectional(
          bottom: BorderSide(color: colors.outlineVariant),
          start: widget.isCurrent
              ? BorderSide(color: colors.primary, width: 6)
              : BorderSide.none,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Center(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: Text(
                    l10n.number(ayah.numberInSurah),
                    style: TextStyle(
                      color: colors.onPrimaryContainer,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: playingThis ? 'pause'.tr : 'play'.tr,
                onPressed: widget.onPlay,
                icon: Icon(
                  playingThis
                      ? Icons.pause_circle_outline_rounded
                      : Icons.play_circle_outline_rounded,
                  color: colors.primary,
                ),
              ),
              IconButton(
                tooltip: widget.isBookmarked
                    ? 'bookmark_remove'.tr
                    : 'bookmark_add'.tr,
                onPressed: widget.onBookmark,
                icon: Icon(
                  widget.isBookmarked
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  color: colors.primary,
                ),
              ),
              PopupMenuButton<AyahAction>(
                tooltip: 'more_actions'.tr,
                onSelected: widget.onAction,
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: AyahAction.share,
                    child: Text('share_ayah'.tr),
                  ),
                  PopupMenuItem(
                    value: AyahAction.copy,
                    child: Text('copy_ayah'.tr),
                  ),
                  PopupMenuItem(
                    value: AyahAction.lastRead,
                    child: Text('mark_last_read'.tr),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Quran text: shown exactly as stored, always right to left.
          Obx(
            () => Text(
              ayah.textArabic,
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontFamily: AppFonts.quran,
                fontSize: 26 * settings.arabicScale.value,
                color: colors.onSurface,
                height: settings.lineSpacing.value,
              ),
            ),
          ),
          Obx(
            () => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (settings.showBangla.value)
                  _translation(ayah.textBangla, AppFonts.bangla, 16),
                if (settings.showEnglish.value)
                  _translation(ayah.textEnglish, AppFonts.latin, 14),
                ..._notes(
                  bangla: settings.showBangla.value,
                  english: settings.showEnglish.value,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _translation(String text, String font, double size) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Text(
      text,
      textDirection: TextDirection.ltr,
      style: TextStyle(fontFamily: font, fontSize: size, height: 1.5),
    ),
  );

  List<Widget> _notes({required bool bangla, required bool english}) {
    final notes = [
      if (bangla && widget.ayah.noteBangla.isNotEmpty)
        (widget.ayah.noteBangla, AppFonts.bangla),
      if (english && widget.ayah.noteEnglish.isNotEmpty)
        (widget.ayah.noteEnglish, AppFonts.latin),
    ];
    if (notes.isEmpty) return const [];
    return [
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton.icon(
          onPressed: () => setState(() => _showNotes = !_showNotes),
          style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
          icon: Icon(_showNotes ? Icons.expand_less : Icons.expand_more),
          label: Text('footnotes'.tr),
        ),
      ),
      if (_showNotes)
        for (final (text, font) in notes)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              text,
              textDirection: TextDirection.ltr,
              style: TextStyle(
                fontFamily: font,
                fontSize: 13,
                height: 1.5,
                color: context.colors.onSurfaceVariant,
              ),
            ),
          ),
    ];
  }
}
