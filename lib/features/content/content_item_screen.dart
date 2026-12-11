import 'package:amarislam/app/coming_soon_screen.dart';
import 'package:amarislam/core/app_log.dart';
import 'package:amarislam/core/constants/app_info.dart';
import 'package:amarislam/core/widgets/state_views.dart';
import 'package:amarislam/features/content/content_repository.dart';
import 'package:amarislam/features/content/prayer_pose.dart';
import 'package:amarislam/features/quran/ayah_share.dart';
import 'package:amarislam/features/quran/models/ayah_model.dart';
import 'package:amarislam/features/quran/quran_repository.dart';
import 'package:amarislam/features/quran/widgets/reading_sheet.dart';
import 'package:amarislam/features/settings/settings_controller.dart';
import 'package:amarislam/theme/app_fonts.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class _Loaded {
  const _Loaded(
    this.module,
    this.item, [
    this.ayahs = const [],
    this.quran,
    this.surahName = '',
  ]);

  final ContentModule module;
  final ContentItem? item;

  /// Filled for items that are verses of the Quran.
  final List<Ayah> ayahs;
  final QuranMeta? quran;
  final String surahName;
}

/// One item: Arabic, translations, references, and where the text came from.
class ContentItemScreen extends StatefulWidget {
  const ContentItemScreen({super.key, required this.module, required this.id});

  final String module;
  final String id;

  @override
  State<ContentItemScreen> createState() => _ContentItemScreenState();
}

class _ContentItemScreenState extends State<ContentItemScreen> {
  final _settings = Get.find<SettingsController>();
  final _favourites = Get.find<ContentFavourites>();
  late String _id = widget.id;
  late Future<_Loaded> _data = _load();

  Future<_Loaded> _load() async {
    final module = await Get.find<ContentRepository>().module(widget.module);
    final item = module.items.firstWhereOrNull((i) => i.id == _id);
    final range = item?.quran;
    if (range == null) return _Loaded(module, item);
    final quran = Get.find<QuranRepository>();
    final surah = await quran.ayahs(range.surah);
    return _Loaded(
      module,
      item,
      surah.sublist(range.from - 1, range.to),
      await quran.meta(),
      (await quran.surahs())[range.surah - 1].nameEnglish,
    );
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _data,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        AppLog.error('content', snapshot.error!);
        return Scaffold(
          appBar: AppBar(),
          body: ErrorStateView(
            onRetry: () => setState(() {
              _data = _load();
            }),
          ),
        );
      }
      final data = snapshot.data;
      if (data == null) return const Scaffold(body: LoadingView());
      final item = data.item;
      return item == null ? const ComingSoonScreen() : _page(data, item);
    },
  );

  Widget _page(_Loaded data, ContentItem item) {
    final language = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final source = data.module.sources[item.sourceId]!;
    return Scaffold(
      appBar: AppBar(
        title: Text('module_${widget.module}'.tr),
        actions: [
          Obx(() {
            final saved = _favourites.ids.contains(item.id);
            return IconButton(
              tooltip: saved ? 'favourite_remove'.tr : 'favourite_add'.tr,
              icon: Icon(saved ? Icons.favorite : Icons.favorite_border),
              onPressed: () => _favourites.toggle(item.id),
            );
          }),
          IconButton(
            tooltip: 'share'.tr,
            icon: const Icon(Icons.share),
            onPressed: () => SharePlus.instance.share(
              ShareParams(text: _shareText(data, item, language)),
            ),
          ),
          IconButton(
            tooltip: 'reading_settings'.tr,
            icon: const Icon(Icons.text_fields),
            onPressed: () => showReadingSheet(context),
          ),
        ],
      ),
      body: ListView(
        // A new item starts at the top.
        key: ValueKey(item.id),
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          16 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          if (!item.approved) _pendingNotice(theme),
          if (data.module.isGuide)
            Text(
              pick(data.module.method, language),
              style: theme.textTheme.bodySmall,
            ),
          Text(pick(item.title, language), style: theme.textTheme.titleMedium),
          if (item.pose != null) ...[
            const SizedBox(height: 12),
            PrayerPose(key: ValueKey(item.id), pose: item.pose!),
          ],
          Obx(() => _body(data, item, theme)),
          if (item.note.isNotEmpty) ...[
            const SizedBox(height: 20),
            _differences(item, language, theme),
          ],
          if (item.grade.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text('grade'.tr, style: theme.textTheme.titleSmall),
            Text(pick(item.grade, language)),
          ],
          const SizedBox(height: 20),
          Text('references'.tr, style: theme.textTheme.titleSmall),
          for (final reference in item.references)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(pick(reference.label, language)),
              trailing: const Icon(Icons.open_in_new),
              onTap: () => _open(Uri.parse(reference.url)),
            ),
          Text(
            [
              source.name,
              source.license,
              if (source.retrieved != null) source.retrieved!,
            ].join(' · '),
            style: theme.textTheme.bodySmall,
          ),
          if (data.module.isGuide) ..._guideControls(data.module, item),
          const SizedBox(height: 12),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () => _report(item),
              icon: const Icon(Icons.flag_outlined),
              label: Text('report_issue'.tr),
            ),
          ),
        ],
      ),
    );
  }

  Widget _differences(ContentItem item, String language, ThemeData theme) =>
      Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('differences'.tr, style: theme.textTheme.titleSmall),
              const SizedBox(height: 4),
              Text(pick(item.note, language)),
            ],
          ),
        ),
      );

  /// The checklist tick, and the steps before and after in the same section.
  List<Widget> _guideControls(ContentModule module, ContentItem item) {
    final section = [
      for (final i in module.items)
        if (i.category == item.category) i,
    ];
    final at = section.indexWhere((i) => i.id == item.id);
    void show(ContentItem other) => setState(() {
      _id = other.id;
      _data = _load();
    });

    return [
      Obx(
        () => CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          title: Text('learned'.tr),
          value: _favourites.learned.contains(item.id),
          onChanged: (_) => _favourites.toggleLearned(item.id),
        ),
      ),
      Row(
        children: [
          if (at > 0)
            Expanded(
              child: OutlinedButton(
                onPressed: () => show(section[at - 1]),
                child: Text('previous'.tr),
              ),
            ),
          if (at > 0 && at < section.length - 1) const SizedBox(width: 12),
          if (at < section.length - 1)
            Expanded(
              child: FilledButton(
                onPressed: () => show(section[at + 1]),
                child: Text('next'.tr),
              ),
            ),
        ],
      ),
    ];
  }

  Widget _pendingNotice(ThemeData theme) => Card(
    color: theme.colorScheme.errorContainer,
    margin: const EdgeInsets.only(bottom: 16),
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Text(
        'content_pending'.tr,
        style: TextStyle(color: theme.colorScheme.onErrorContainer),
      ),
    ),
  );

  /// The Arabic and the translations the user has switched on.
  Widget _body(_Loaded data, ContentItem item, ThemeData theme) {
    final bangla = _settings.showBangla.value;
    final english = _settings.showEnglish.value;
    final arabicStyle = TextStyle(
      fontFamily: AppFonts.quran,
      fontSize: 26 * _settings.arabicScale.value,
      height: _settings.lineSpacing.value,
      color: theme.colorScheme.onSurface,
    );

    Widget arabic(String text) => Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Text(
        text,
        textDirection: TextDirection.rtl,
        textAlign: TextAlign.right,
        style: arabicStyle,
      ),
    );

    Widget translation(String text, String font, [double size = 15]) => Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Text(
        text,
        textDirection: TextDirection.ltr,
        style: TextStyle(fontFamily: font, fontSize: size, height: 1.5),
      ),
    );

    // If the chosen language has no text for this item, show what there is.
    final available = item.text.keys.toList();
    final wanted = [if (bangla) 'bn', if (english) 'en'];
    final shown = wanted.any(available.contains)
        ? wanted.where(available.contains)
        : wanted.isEmpty
        ? const <String>[]
        : available;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (item.arabic != null) arabic(item.arabic!),
        for (final language in shown)
          translation(
            item.text[language]!,
            language == 'bn' ? AppFonts.bangla : AppFonts.latin,
          ),
        for (final ayah in data.ayahs) ...[
          arabic(ayah.textArabic),
          if (bangla) translation(ayah.textBangla, AppFonts.bangla),
          if (bangla && ayah.noteBangla.isNotEmpty)
            translation(ayah.noteBangla, AppFonts.bangla, 13),
          if (english) translation(ayah.textEnglish, AppFonts.latin),
          if (english && ayah.noteEnglish.isNotEmpty)
            translation(ayah.noteEnglish, AppFonts.latin, 13),
        ],
      ],
    );
  }

  String _shareText(_Loaded data, ContentItem item, String language) {
    final source = data.module.sources[item.sourceId]!;
    final bangla = _settings.showBangla.value;
    final english = _settings.showEnglish.value;
    return [
      if (!item.approved) 'content_pending'.tr,
      pick(item.title, language),
      if (item.arabic != null) item.arabic!,
      ...item.text.values,
      for (final ayah in data.ayahs)
        ayahShareText(
          ayah,
          surahName: data.surahName,
          meta: data.quran!,
          bangla: bangla,
          english: english,
        ),
      if (item.grade.isNotEmpty) pick(item.grade, language),
      if (item.note.isNotEmpty) pick(item.note, language),
      for (final r in item.references) '${pick(r.label, language)}\n${r.url}',
      '${source.name} — ${source.license}',
    ].join('\n\n');
  }

  /// Opens an email draft that names the item, for the user to describe it.
  Future<void> _report(ContentItem item) {
    final subject = 'report_subject'.trParams({'id': item.id});
    return _open(
      Uri.parse(
        'mailto:${AppInfo.contentReportEmail}'
        '?subject=${Uri.encodeComponent(subject)}'
        '&body=${Uri.encodeComponent('report_body'.tr)}',
      ),
    );
  }

  Future<void> _open(Uri uri) async {
    var opened = false;
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      // Reported to the user below.
    }
    if (!opened) {
      Get.snackbar(
        'error'.tr,
        'cannot_open_link'.tr,
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }
}
