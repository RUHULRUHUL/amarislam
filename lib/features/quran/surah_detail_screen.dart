import 'dart:async';

import 'package:amarislam/core/app_log.dart';
import 'package:amarislam/core/constants/app_image.dart';
import 'package:amarislam/core/widgets/state_views.dart';
import 'package:amarislam/features/quran/audio/quran_audio.dart';
import 'package:amarislam/features/quran/ayah_share.dart';
import 'package:amarislam/features/quran/models/ayah_model.dart';
import 'package:amarislam/features/quran/models/surah_model.dart';
import 'package:amarislam/features/quran/quran_repository.dart';
import 'package:amarislam/features/quran/reading_store.dart';
import 'package:amarislam/features/quran/surah_name.dart';
import 'package:amarislam/features/quran/widgets/ayah_tile.dart';
import 'package:amarislam/features/quran/widgets/player_bar.dart';
import 'package:amarislam/features/quran/widgets/reading_sheet.dart';
import 'package:amarislam/features/settings/settings_controller.dart';
import 'package:amarislam/localization/app_language.dart';
import 'package:amarislam/localization/formatters.dart';
import 'package:amarislam/localization/locale_controller.dart';
import 'package:amarislam/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:just_audio/just_audio.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';
import 'package:share_plus/share_plus.dart';

class SurahDetailScreen extends StatefulWidget {
  const SurahDetailScreen({super.key, required this.surah, this.initialAyah});

  final Surah surah;

  /// Verse to open at. Without one, reading resumes where it stopped.
  final int? initialAyah;

  @override
  State<SurahDetailScreen> createState() => _SurahDetailScreenState();
}

class _SurahDetailScreenState extends State<SurahDetailScreen> {
  final _repository = Get.find<QuranRepository>();
  final _store = Get.find<ReadingStore>();
  final _audio = Get.find<QuranAudio>();
  final _scroll = ItemScrollController();
  final _positions = ItemPositionsListener.create();

  List<Ayah>? _ayahs;
  QuranMeta? _meta;
  bool _failed = false;

  /// List index 0 is the header, so a verse's index is its number.
  late final int _start = _startAyah();

  Timer? _readTimer;
  Worker? _follow;
  Worker? _failures;
  late final AppLifecycleListener _lifecycle;

  int get _number => widget.surah.number;

  int _startAyah() {
    final last = _store.lastRead;
    final wanted =
        widget.initialAyah ?? (last?.$1 == _number ? last!.$2 : null);
    if (wanted == null || wanted <= 1) return 0;
    return wanted.clamp(1, widget.surah.numberOfAyahs);
  }

  @override
  void initState() {
    super.initState();
    _load();
    _positions.itemPositions.addListener(_onScroll);
    // Keep the verse being recited on screen.
    _follow = ever(_audio.index, (int? i) {
      if (i != null && _audio.surah.value == _number) _show(i + 1);
    });
    _failures = ever(_audio.failures, (_) {
      if (_audio.failedSurah == _number) _tell('error'.tr, 'audio_error'.tr);
    });
    // Save at once if the app is put away, in case it is then killed.
    _lifecycle = AppLifecycleListener(
      onInactive: () {
        if (_takePendingScroll()) _recordReading();
      },
    );
  }

  Future<void> _load() async {
    if (_failed) setState(() => _failed = false);
    try {
      final ayahs = await _repository.ayahs(_number);
      final meta = await _repository.meta();
      if (!mounted) return;
      setState(() {
        _ayahs = ayahs;
        _meta = meta;
      });
    } catch (e) {
      AppLog.error('surah_screen', e);
      if (mounted) setState(() => _failed = true);
    }
  }

  void _onScroll() {
    _readTimer?.cancel();
    // Verses count as read after they stay on screen for a moment.
    _readTimer = Timer(const Duration(seconds: 2), _recordReading);
  }

  /// True if a scroll was still waiting to be saved, which is then up to the
  /// caller. Without one there is nothing new, and saving again would undo
  /// "mark as last read".
  bool _takePendingScroll() {
    final pending = _readTimer?.isActive ?? false;
    _readTimer?.cancel();
    return pending;
  }

  /// Verse numbers on screen: where reading is, and all that are fully seen.
  ({int top, List<int> seen})? _onScreen() {
    if (_ayahs == null) return null;
    final visible =
        _positions.itemPositions.value
            .where(
              (p) =>
                  p.index > 0 &&
                  p.itemTrailingEdge > 0.15 &&
                  p.itemLeadingEdge < 0.85,
            )
            .toList()
          ..sort((a, b) => a.index.compareTo(b.index));
    if (visible.isEmpty) return null;
    // The first verse whose beginning is on screen, else the one filling it.
    final top = visible.firstWhere(
      (p) => p.itemLeadingEdge >= -0.05,
      orElse: () => visible.first,
    );
    return (
      top: top.index,
      seen: [
        top.index,
        for (final p in visible)
          if (p.itemTrailingEdge <= 1.05) p.index,
      ],
    );
  }

  void _recordReading() {
    final now = _onScreen();
    if (now == null || !mounted) return;
    _store.saveLastRead(_number, now.top);
    _store.markRead(
      _number,
      now.seen.reduce((a, b) => a > b ? a : b),
      now.seen.map((i) => _ayahs![i - 1].number),
    );
  }

  void _show(int index) {
    if (!_scroll.isAttached) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _scroll.jumpTo(index: index, alignment: 0.02);
    } else {
      _scroll.scrollTo(
        index: index,
        alignment: 0.02,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  @override
  void dispose() {
    // Left mid-scroll: keep the position, without counting the verses as read.
    // Deferred: widgets are locked now.
    final left = _takePendingScroll() ? _onScreen()?.top : null;
    if (left != null) {
      scheduleMicrotask(() => _store.saveLastRead(_number, left));
    }
    _follow?.dispose();
    _failures?.dispose();
    _lifecycle.dispose();
    _positions.itemPositions.removeListener(_onScroll);
    // Recitation belongs to this screen. Deferred: widgets are locked now.
    if (_audio.surah.value == _number) scheduleMicrotask(_audio.stop);
    super.dispose();
  }

  Future<void> _play(int i) async {
    final ayahs = _ayahs;
    if (ayahs == null) return;
    try {
      if (_audio.surah.value == _number && _audio.index.value == i) {
        await _audio.toggle();
      } else {
        await _audio.play(ayahs, i, widget.surah.localName);
      }
    } on PlayerInterruptedException {
      // Left the screen or picked another verse while it was still loading.
    } catch (e) {
      await _audio.fail(e);
    }
  }

  void _tell(String title, String message) =>
      Get.snackbar(title, message, snackPosition: SnackPosition.BOTTOM);

  Future<void> _onAction(Ayah ayah, AyahAction action) async {
    final settings = Get.find<SettingsController>();
    final text = ayahShareText(
      ayah,
      surahName: widget.surah.localName,
      meta: _meta!,
      bangla: settings.showBangla.value,
      english: settings.showEnglish.value,
    );
    switch (action) {
      case AyahAction.share:
        await SharePlus.instance.share(ShareParams(text: text));
      case AyahAction.copy:
        await Clipboard.setData(ClipboardData(text: text));
        _tell('success'.tr, 'copied'.tr);
      case AyahAction.lastRead:
        _readTimer?.cancel();
        await _store.saveLastRead(_number, ayah.numberInSurah);
        _tell('success'.tr, 'marked_last_read'.tr);
    }
  }

  Future<void> _jumpDialog() async {
    final ayah = await showDialog<int>(
      context: context,
      builder: (_) => _JumpDialog(count: widget.surah.numberOfAyahs),
    );
    if (ayah != null && mounted) _show(ayah);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
        title: Text(widget.surah.localName),
        actions: [
          Obx(() {
            _store.revision.value;
            final favourite = _store.isFavourite(_number);
            return IconButton(
              tooltip: favourite ? 'favourite_remove'.tr : 'favourite_add'.tr,
              onPressed: () => _store.toggleFavourite(_number),
              icon: Icon(favourite ? Icons.star_rounded : Icons.star_border),
            );
          }),
          IconButton(
            tooltip: 'jump_to_ayah'.tr,
            onPressed: _jumpDialog,
            icon: const Icon(Icons.pin_outlined),
          ),
          IconButton(
            tooltip: 'reading_settings'.tr,
            onPressed: () => showReadingSheet(context),
            icon: const Icon(Icons.text_fields_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(child: _body()),
          Obx(
            () => _audio.surah.value == _number
                ? PlayerBar(surahName: widget.surah.localName)
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  Widget _body() {
    if (_failed) return ErrorStateView(onRetry: _load);
    final ayahs = _ayahs;
    if (ayahs == null) return const LoadingView();
    return ScrollablePositionedList.builder(
      itemScrollController: _scroll,
      itemPositionsListener: _positions,
      initialScrollIndex: _start,
      itemCount: ayahs.length + 1,
      itemBuilder: (context, i) => i == 0 ? _header() : _verse(ayahs, i - 1),
    );
  }

  Widget _header() {
    final colors = context.colors;
    return Container(
      decoration: BoxDecoration(
        color: colors.primary,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
        image: const DecorationImage(
          image: AssetImage(AppImage.quranHeader),
          fit: BoxFit.cover,
          opacity: 0.1,
        ),
      ),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(
        children: [
          Text(
            [
              widget.surah.revelationType.toLowerCase().tr,
              'verses'.trParams({
                'count': l10n.number(widget.surah.numberOfAyahs),
              }),
            ].join(' • '),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: colors.onPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => _play(0),
            style: FilledButton.styleFrom(
              backgroundColor: colors.onPrimary,
              foregroundColor: colors.primary,
              minimumSize: const Size(48, 48),
            ),
            icon: const Icon(Icons.play_arrow_rounded),
            label: Text('play_surah'.tr),
          ),
        ],
      ),
    );
  }

  Widget _verse(List<Ayah> ayahs, int i) {
    final ayah = ayahs[i];
    final tile = Obx(() {
      _store.revision.value;
      final current = _audio.surah.value == _number && _audio.index.value == i;
      return AyahTile(
        ayah: ayah,
        isCurrent: current,
        isPlaying: current && _audio.playing.value,
        isBookmarked: _store.isBookmarked(_number, ayah.numberInSurah),
        onPlay: () => _play(i),
        onBookmark: () => _store.toggleBookmark(
          _number,
          widget.surah.nameEnglish,
          ayah.numberInSurah,
        ),
        onAction: (action) => _onAction(ayah, action),
      );
    });
    if (!_meta!.juzStarts.contains((_number, ayah.numberInSurah))) return tile;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          color: context.colors.surfaceContainer,
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            'juz_n'.trParams({'n': l10n.number(ayah.juz)}),
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        tile,
      ],
    );
  }
}

class _JumpDialog extends StatefulWidget {
  const _JumpDialog({required this.count});

  final int count;

  @override
  State<_JumpDialog> createState() => _JumpDialogState();
}

class _JumpDialogState extends State<_JumpDialog> {
  final _input = TextEditingController();

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _submit() {
    // Accepts Bangla and Arabic digits too.
    final value = int.tryParse(
      Formatters.digits(_input.text.trim(), DigitStyle.latin),
    );
    if (value != null && value >= 1 && value <= widget.count) {
      Navigator.pop(context, value);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: Text('jump_to_ayah'.tr),
    content: TextField(
      controller: _input,
      autofocus: true,
      keyboardType: TextInputType.number,
      onSubmitted: (_) => _submit(),
      decoration: InputDecoration(
        labelText: 'ayah_range'.trParams({'count': l10n.number(widget.count)}),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text('cancel'.tr),
      ),
      FilledButton(onPressed: _submit, child: Text('go'.tr)),
    ],
  );
}
