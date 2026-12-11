import 'package:amarislam/app/routes.dart';
import 'package:amarislam/core/widgets/spacing.dart';
import 'package:amarislam/core/widgets/state_views.dart';
import 'package:amarislam/features/quran/models/surah_model.dart';
import 'package:amarislam/features/quran/quran_controller.dart';
import 'package:amarislam/localization/app_language.dart';
import 'package:amarislam/localization/locale_controller.dart';
import 'package:amarislam/storage/hive_helper.dart';
import 'package:amarislam/theme/app_fonts.dart';
import 'package:amarislam/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

class QuranScreen extends StatefulWidget {
  const QuranScreen({super.key});

  @override
  State<QuranScreen> createState() => _QuranScreenState();
}

class _QuranScreenState extends State<QuranScreen> {
  // Get.find এর বদলে Get.put ব্যবহার করা নিরাপদ যদি এটিই প্রথম স্ক্রিন হয়
  final QuranController controller = Get.put(QuranController());
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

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
            final surahs = controller.filteredSurahs.toList();
            final lastRead = HiveHelper().getLastRead();
            final lastSurah = controller.allSurahs.firstWhereOrNull(
              (s) => s.number == lastRead['surah'],
            );
            return SliverMainAxisGroup(
              slivers: [
                if (lastSurah != null)
                  SliverToBoxAdapter(
                    child: _buildLastReadCard(lastSurah, lastRead['ayah'] ?? 1),
                  ),
                if (surahs.isEmpty)
                  SliverToBoxAdapter(child: EmptyView(message: 'no_surah'.tr))
                else
                  SliverPadding(
                    padding: EdgeInsets.all(15.w),
                    sliver: SliverList.builder(
                      itemCount: surahs.length,
                      itemBuilder: (context, index) =>
                          _buildSurahItem(surahs[index]),
                    ),
                  ),
              ],
            );
          }),
        ],
      ),
    );
  }

  /// The surah name in the interface language.
  String _name(Surah surah) => switch (l10n.language.value) {
    AppLanguage.bn => surah.nameBangla,
    AppLanguage.ar => surah.nameArabic,
    AppLanguage.en => surah.nameEnglish,
  };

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
                  const SizedBox(width: 48),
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
                    onChanged: controller.filterSurah,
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

  Widget _buildLastReadCard(Surah surah, int ayah) {
    final colors = context.colors;
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 15.w, vertical: 15.h),
      padding: EdgeInsets.all(20.w),
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Icon(Icons.menu_book, color: colors.onPrimaryContainer, size: 30),
          15.width,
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
                      style: TextStyle(
                        color: colors.onPrimaryContainer,
                        fontSize: 14.sp,
                      ),
                    ),
                    Text(
                      'surah_ayah'.trParams({
                        'surah': _name(surah),
                        'ayah': l10n.number(ayah),
                      }),
                      style: TextStyle(
                        color: colors.onPrimaryContainer,
                        fontWeight: FontWeight.bold,
                        fontSize: 18.sp,
                      ),
                    ),
                  ],
                ),
                FilledButton(
                  onPressed: () => Get.toNamed(Routes.surahPath(surah.number)),
                  child: Text('continue'.tr),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSurahItem(Surah surah) {
    final colors = context.colors;
    final verses = 'verses'.trParams({
      'count': l10n.number(surah.numberOfAyahs),
    });
    return Padding(
      padding: EdgeInsets.only(bottom: 20.h),
      child: Card(
        child: InkWell(
          onTap: () => Get.toNamed(Routes.surahPath(surah.number)),
          child: Padding(
            padding: EdgeInsets.all(20.w),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 30.h,
                  backgroundColor: colors.primaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(2),
                    child: FittedBox(
                      child: Text(
                        l10n.number(surah.number),
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: colors.onPrimaryContainer,
                        ),
                      ),
                    ),
                  ),
                ),
                20.width,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _name(surah),
                        style: TextStyle(
                          fontSize: 20.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${surah.revelationType.toLowerCase().tr} • $verses',
                        style: TextStyle(color: colors.onSurfaceVariant),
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
                          fontSize: 28.sp,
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
