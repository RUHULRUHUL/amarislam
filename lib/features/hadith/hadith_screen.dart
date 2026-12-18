import 'package:flutter/material.dart';
import 'package:amarislam/core/widgets/state_views.dart';
import 'package:amarislam/localization/locale_controller.dart';
import 'package:amarislam/theme/app_palette.dart';
import 'package:amarislam/theme/app_theme.dart';
import 'package:get/get.dart';
import 'package:amarislam/app/routes.dart';
import 'package:amarislam/features/content/content_repository.dart';
import 'package:amarislam/features/content/daily_hadith.dart';
import 'package:amarislam/features/content/synced_hadiths.dart';
import 'package:amarislam/features/hadith/hadith_controller.dart';
import 'package:amarislam/features/hadith/hadith_list_screen.dart';
import 'package:amarislam/features/hadith/hadith_detail_screen.dart';
import 'package:amarislam/features/hadith/models/hadith_book.dart';

class HadithScreen extends StatefulWidget {
  const HadithScreen({super.key});

  @override
  State<HadithScreen> createState() => _HadithScreenState();
}

class _HadithScreenState extends State<HadithScreen> {
  final HadithController controller = Get.put(HadithController());

  /// Absent in tests that build the screen without the app's bindings.
  final DailyHadith? _daily = Get.isRegistered<DailyHadith>()
      ? Get.find<DailyHadith>()
      : null;

  @override
  void initState() {
    super.initState();
    _daily?.load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('hadith'.tr)),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const LoadingView();
        }

        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSearchBar(),
              if (controller.isSearching.value)
                _buildSearchResults()
              else ...[
                _buildDailyHadithCard(),
                ListTile(
                  leading: const Icon(Icons.cloud_download_outlined),
                  title: Text('module_hadiths'.tr),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Get.toNamed(Routes.contentPath('hadiths')),
                ),
                _buildSectionHeader('hadith_categories'.tr),
                _buildDailyLifeCategoriesGrid(),
                _buildSectionHeader('hadith_books'.tr),
                _buildBooksGrid(),
              ],
              const SizedBox(height: 30),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Container(
        decoration: BoxDecoration(
          color: context.colors.surfaceContainer,
          borderRadius: BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(
              color: context.colors.shadow.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: TextField(
          onChanged: (value) => controller.searchHadiths(value),
          decoration: InputDecoration(
            hintText: 'hadith_search_hint'.tr,
            prefixIcon: Icon(
              Icons.search_rounded,
              color: context.colors.primary,
            ),
            suffixIcon: Obx(
              () => controller.isSearching.value
                  ? IconButton(
                      icon: const Icon(Icons.clear, size: 20),
                      onPressed: () {
                        controller.searchHadiths("");
                      },
                    )
                  : const SizedBox(),
            ),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 15),
          ),
        ),
      ),
    );
  }

  Widget _buildSearchResults() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Text(
            'search_results'.trParams({
              'count': l10n.number(controller.searchResults.length),
            }),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: controller.searchResults.length,
          itemBuilder: (context, index) {
            final hadith = controller.searchResults[index];
            return ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              title: Text(
                hadith.bangla,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 14),
              ),
              subtitle: Text(
                hadith.reference,
                style: const TextStyle(fontSize: 12),
              ),
              trailing: const Icon(Icons.arrow_forward_ios, size: 14),
              onTap: () => Get.to(
                () => HadithDetailScreen(hadith: hadith, categoryId: "search"),
              ),
            );
          },
        ),
        if (controller.searchResults.isEmpty)
          Padding(
            padding: const EdgeInsets.all(32),
            child: Center(child: Text('no_results'.tr)),
          ),
      ],
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 24, 16, 12),
      child: Text(
        title,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildDailyHadithCard() {
    return Obx(() {
      // A published hadith, when there is one; else the bundled card.
      final item = _daily?.current.value;
      if (item != null) {
        final language = Localizations.localeOf(context).languageCode;
        return _dailyCard(
          text: pick(item.title, language),
          direction: language == 'ar' ? TextDirection.rtl : TextDirection.ltr,
          reference: pick(item.references.first.label, language),
          notice: item.approved ? null : 'content_pending'.tr,
          onTap: () => Get.toNamed(
            Routes.contentItemPath(SyncedHadiths.module, item.id),
          ),
        );
      }
      final hadith = controller.dailyHadith.value;
      if (hadith == null) return const SizedBox();
      return _dailyCard(
        text: hadith.bangla,
        direction: TextDirection.ltr,
        reference: hadith.reference,
        onTap: () => Get.to(
          () => HadithDetailScreen(hadith: hadith, categoryId: "daily"),
        ),
      );
    });
  }

  Widget _dailyCard({
    required String text,
    required TextDirection direction,
    required String reference,
    required VoidCallback onTap,
    String? notice,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: context.colors.primary,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: context.colors.onPrimary.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.star_rounded,
                    color: context.colors.onPrimary,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'todays_hadith'.tr,
                    style: TextStyle(
                      color: context.colors.onPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: context.colors.onPrimary,
                  size: 14,
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              text,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              textDirection: direction,
              style: TextStyle(
                color: context.colors.onPrimary,
                fontSize: 17,
                fontWeight: FontWeight.w600,
                height: 1.6,
              ),
            ),
            if (notice != null) ...[
              const SizedBox(height: 10),
              Text(
                notice,
                style: TextStyle(color: context.colors.onPrimary, fontSize: 12),
              ),
            ],
            const SizedBox(height: 15),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Flexible(
                  child: Text(
                    '— $reference',
                    style: TextStyle(
                      color: context.colors.onPrimary,
                      fontSize: 13,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDailyLifeCategoriesGrid() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: MediaQuery.textScalerOf(context).scale(130),
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        mainAxisExtent: 76 + MediaQuery.textScalerOf(context).scale(48),
      ),
      itemCount: controller.dailyLifeCategories.length,
      itemBuilder: (context, index) {
        final cat = controller.dailyLifeCategories[index];
        final color = AppPalette.fromContent(cat.color, context.colors);
        return InkWell(
          onTap: () {
            Get.to(
              () => HadithListScreen(categoryId: cat.id, title: cat.title),
            );
          },
          child: Container(
            decoration: BoxDecoration(
              color: context.colors.surfaceContainer,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: context.colors.outlineVariant),
              boxShadow: [
                BoxShadow(
                  color: context.colors.shadow.withValues(alpha: 0.02),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(_getIconData(cat.icon), color: color, size: 26),
                ),
                const SizedBox(height: 8),
                Flexible(
                  child: Text(
                    cat.title,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildBooksGrid() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: MediaQuery.textScalerOf(context).scale(190),
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        mainAxisExtent: 100 + MediaQuery.textScalerOf(context).scale(88),
      ),
      itemCount: controller.hadithBooks.length,
      itemBuilder: (context, index) {
        final book = controller.hadithBooks[index];
        return _buildBookCard(book);
      },
    );
  }

  Widget _buildBookCard(HadithBook book) {
    final color = AppPalette.fromContent(book.color, context.colors);
    return InkWell(
      onTap: () {
        Get.to(() => HadithListScreen(categoryId: book.id, title: book.title));
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.colors.surfaceContainer,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: context.colors.outlineVariant),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.05),
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Icon(Icons.menu_book_rounded, color: color, size: 24),
            ),
            const Spacer(),
            Text(
              book.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              book.subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                color: context.colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.list_alt_rounded, size: 14, color: color),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    'hadith_count'.trParams({
                      'count': l10n.number(book.totalHadith),
                    }),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  IconData _getIconData(String iconName) {
    switch (iconName) {
      case 'auto_awesome':
        return Icons.auto_awesome;
      case 'face_retouching_natural':
        return Icons.face_retouching_natural;
      case 'family_restroom':
        return Icons.family_restroom;
      case 'payments':
        return Icons.payments;
      case 'Self_improvement':
        return Icons.self_improvement;
      case 'menu_book':
        return Icons.menu_book;
      case 'volunteer_activism':
        return Icons.volunteer_activism;
      default:
        return Icons.category;
    }
  }
}
