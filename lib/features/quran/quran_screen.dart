import 'package:amarislam/app/routes.dart';
import 'package:amarislam/core/widgets/spacing.dart';
import 'package:amarislam/core/widgets/state_views.dart';
import 'package:amarislam/features/quran/models/surah_model.dart';
import 'package:amarislam/features/quran/quran_controller.dart';
import 'package:amarislam/features/quran/reading_store.dart';
import 'package:amarislam/features/quran/surah_name.dart';
import 'package:amarislam/features/quran/widgets/reading_cards.dart';
import 'package:amarislam/localization/app_language.dart';
import 'package:amarislam/localization/locale_controller.dart';
import 'package:amarislam/theme/app_fonts.dart';
import 'package:amarislam/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

enum _Tab { surahs, juz, saved }

class QuranScreen extends StatefulWidget {
  const QuranScreen({super.key});

  @override
  State<QuranScreen> createState() => _QuranScreenState();
}

class _QuranScreenState extends State<QuranScreen> {
  final QuranController controller = Get.put(QuranController());
  final ReadingStore store = Get.find<ReadingStore>();
  late final _searchController = TextEditingController(
    text: controller.query.value,
  );
  _Tab _tab = _Tab.surahs;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _searchAyahs() =>
      Get.toNamed(Routes.quranSearch, arguments: _searchController.text.trim());

  void _open(int surah, {int? ayah}) =>
      Get.toNamed(Routes.surahPath(surah, ayah: ayah));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _buildHeader(context)),
          Obx(() {
            if (controller.isLoading.value) {
              return const SliverFillRemaining(child: LoadingView());
            }
            if (controller.failed.value) {
              return SliverFillRemaining(
                child: ErrorStateView(onRetry: controller.load),
              );
            }
            store.revision.value;
            return SliverMainAxisGroup(
              slivers: [
                SliverToBoxAdapter(child: _buildTabs()),
                ...switch (_tab) {
                  _Tab.surahs => _surahTab(),
                  _Tab.juz => [_juzList()],
                  _Tab.saved => [_savedList()],
                },
              ],
            );
          }),
        ],
      ),
    );
  }

  Widget _buildTabs() => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
    child: Wrap(
      spacing: 8,
      children: [
        for (final tab in _Tab.values)
          ChoiceChip(
            label: Text('quran_tab_${tab.name}'.tr),
            labelStyle: TextStyle(
              fontWeight: FontWeight.w600,
              color: _tab == tab
                  ? context.colors.onSecondaryContainer
                  : context.colors.onSurface,
            ),
            selected: _tab == tab,
            onSelected: (_) => setState(() => _tab = tab),
          ),
      ],
    ),
  );

  List<Widget> _surahTab() {
    final surahs = controller.filteredSurahs.toList();
    final searching = controller.query.value.trim().isNotEmpty;
    final last = store.lastRead;
    final lastSurah = last == null ? null : controller.surah(last.$1);
    return [
      SliverToBoxAdapter(
        child: Column(
          children: [
            if (searching)
              ListTile(
                leading: const Icon(Icons.manage_search_rounded),
                title: Text(
                  'search_in_ayahs'.trParams({
                    'q': controller.query.value.trim(),
                  }),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: _searchAyahs,
              )
            else ...[
              if (lastSurah != null)
                LastReadCard(
                  surahName: lastSurah.localName,
                  ayah: last!.$2,
                  onContinue: () => _open(lastSurah.number),
                ),
              DailyGoalCard(store: store),
            ],
          ],
        ),
      ),
      if (surahs.isEmpty)
        SliverToBoxAdapter(child: EmptyView(message: 'no_surah'.tr))
      else
        SliverPadding(
          padding: const EdgeInsets.all(16),
          sliver: SliverList.builder(
            itemCount: surahs.length,
            itemBuilder: (context, i) => _surahCard(surahs[i]),
          ),
        ),
    ];
  }

  Widget _juzList() => SliverPadding(
    padding: const EdgeInsets.all(16),
    sliver: SliverList.builder(
      itemCount: controller.juzStarts.length,
      itemBuilder: (context, i) {
        final (surah, ayah) = controller.juzStarts[i];
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Card(
            child: ListTile(
              leading: _numberBadge(i + 1),
              title: Text('juz_n'.trParams({'n': l10n.number(i + 1)})),
              subtitle: Text(
                'surah_ayah'.trParams({
                  'surah': controller.surah(surah)!.localName,
                  'ayah': l10n.number(ayah),
                }),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _open(surah, ayah: ayah),
            ),
          ),
        );
      },
    ),
  );

  Widget _savedList() {
    final favourites = store.favourites;
    final bookmarks = store.bookmarks;
    if (favourites.isEmpty && bookmarks.isEmpty) {
      return SliverToBoxAdapter(child: EmptyView(message: 'nothing_saved'.tr));
    }
    Widget heading(String key) => Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
      child: Text(key.tr, style: const TextStyle(fontWeight: FontWeight.w600)),
    );
    return SliverPadding(
      padding: const EdgeInsets.all(16),
      sliver: SliverList.list(
        children: [
          if (favourites.isNotEmpty) heading('favourite_surahs'),
          for (final number in favourites)
            if (controller.surah(number) case final surah?) _surahCard(surah),
          if (bookmarks.isNotEmpty) heading('bookmarked_ayahs'),
          for (final b in bookmarks)
            if (controller.surah(b.surahNumber) case final surah?)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    leading: const Icon(Icons.bookmark_rounded),
                    title: Text(
                      'surah_ayah'.trParams({
                        'surah': surah.localName,
                        'ayah': l10n.number(b.ayahNumber),
                      }),
                    ),
                    trailing: IconButton(
                      tooltip: 'bookmark_remove'.tr,
                      icon: const Icon(Icons.delete_outline_rounded),
                      onPressed: () => store.toggleBookmark(
                        b.surahNumber,
                        b.surahName,
                        b.ayahNumber,
                      ),
                    ),
                    onTap: () => _open(b.surahNumber, ayah: b.ayahNumber),
                  ),
                ),
              ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final colors = context.colors;
    // Status bar icons must contrast with the header, which is light in the
    // dark theme.
    final light =
        ThemeData.estimateBrightnessForColor(colors.primary) ==
        Brightness.light;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: light ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light,
      child: _headerBody(context, colors),
    );
  }

  Widget _headerBody(BuildContext context, ColorScheme colors) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: colors.primary,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(35)),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
              child: Row(
                children: [
                  if (Navigator.canPop(context))
                    BackButton(color: colors.onPrimary)
                  else
                    const SizedBox(width: 48),
                  Expanded(
                    child: Text(
                      'al_quran'.tr,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: colors.onPrimary,
                        fontSize: 28.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'search_ayahs'.tr,
                    onPressed: _searchAyahs,
                    icon: Icon(
                      Icons.manage_search_rounded,
                      color: colors.onPrimary,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 20.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'search_surah'.tr,
                    style: TextStyle(color: colors.onPrimary, fontSize: 16),
                  ),
                  10.height,
                  TextField(
                    controller: _searchController,
                    onChanged: (value) {
                      if (_tab != _Tab.surahs) {
                        setState(() => _tab = _Tab.surahs);
                      }
                      controller.filterSurah(value);
                    },
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _searchAyahs(),
                    style: TextStyle(fontSize: 16.sp),
                    decoration: InputDecoration(
                      hintText: 'search_surah_hint'.tr,
                      prefixIcon: Icon(Icons.search, color: colors.primary),
                      filled: true,
                      fillColor: colors.surface,
                      border: OutlineInputBorder(
                        borderSide: BorderSide.none,
                        borderRadius: BorderRadius.circular(15),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            20.height,
          ],
        ),
      ),
    );
  }

  Widget _numberBadge(int number) => CircleAvatar(
    radius: 22,
    backgroundColor: context.colors.primaryContainer,
    child: Padding(
      padding: const EdgeInsets.all(4),
      child: FittedBox(
        child: Text(
          l10n.number(number),
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: context.colors.onPrimaryContainer,
          ),
        ),
      ),
    ),
  );

  Widget _surahCard(Surah surah) {
    final colors = context.colors;
    final verses = 'verses'.trParams({
      'count': l10n.number(surah.numberOfAyahs),
    });
    final read = store.furthest(surah.number);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: InkWell(
          onTap: () => _open(surah.number),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                _numberBadge(surah.number),
                14.width,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        surah.localName,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${surah.revelationType.toLowerCase().tr} • $verses',
                        style: TextStyle(color: colors.onSurfaceVariant),
                      ),
                      if (read > 0)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: LinearProgressIndicator(
                            value: read / surah.numberOfAyahs,
                            semanticsLabel: 'reading_progress'.tr,
                          ),
                        ),
                    ],
                  ),
                ),
                // The Arabic name is already the title in Arabic.
                if (l10n.language.value != AppLanguage.ar)
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        surah.nameArabic,
                        textDirection: TextDirection.rtl,
                        style: TextStyle(
                          fontFamily: AppFonts.quran,
                          fontSize: 22,
                          color: colors.primary,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
