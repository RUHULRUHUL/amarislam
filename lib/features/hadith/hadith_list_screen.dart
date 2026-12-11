import 'package:flutter/material.dart';
import 'package:amarislam/core/constants/app_info.dart';
import 'package:amarislam/core/widgets/state_views.dart';
import 'package:amarislam/localization/locale_controller.dart';
import 'package:amarislam/theme/app_fonts.dart';
import 'package:amarislam/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';
import 'package:amarislam/features/hadith/hadith_controller.dart';
import 'package:amarislam/features/hadith/hadith_detail_screen.dart';
import 'package:amarislam/features/hadith/models/hadith_model.dart';

class HadithListScreen extends StatefulWidget {
  final String categoryId;
  final String title;

  const HadithListScreen({
    super.key,
    required this.categoryId,
    required this.title,
  });

  @override
  State<HadithListScreen> createState() => _HadithListScreenState();
}

class _HadithListScreenState extends State<HadithListScreen> {
  final HadithController controller = Get.find<HadithController>();

  String get categoryId => widget.categoryId;

  @override
  void initState() {
    super.initState();
    // After the frame: loading changes state that is already being watched.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => controller.loadHadithsByCategory(categoryId),
    );
  }

  void _shareHadith(HadithModel hadith) {
    SharePlus.instance.share(
      ShareParams(
        text:
            '${hadith.arabic}\n\n'
            '${hadith.bangla}\n\n'
            '${'reference'.tr}: ${hadith.reference}\n\n'
            '${'get_app'.trParams({'url': AppInfo.storeUrl})}',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Obx(() {
        if (controller.isLoading.value) return const LoadingView();

        if (controller.categoryHadiths.isEmpty) {
          return EmptyView(message: 'no_hadith'.tr);
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: controller.categoryHadiths.length,
          itemBuilder: (context, index) {
            final hadith = controller.categoryHadiths[index];
            return InkWell(
              onTap: () => Get.to(
                () =>
                    HadithDetailScreen(hadith: hadith, categoryId: categoryId),
              ),
              child: _buildHadithCard(hadith, index + 1),
            );
          },
        );
      }),
    );
  }

  Widget _buildHadithCard(HadithModel hadith, int index) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: context.colors.surfaceContainer,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: context.colors.shadow.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header with Index and Narrator
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 15, 20, 10),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 14,
                  backgroundColor: context.colors.primaryContainer,
                  child: Text(
                    l10n.number(index),
                    style: TextStyle(
                      color: context.colors.onPrimaryContainer,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    hadith.narrator,
                    style: TextStyle(
                      color: context.colors.onSurfaceVariant,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                Obx(
                  () => IconButton(
                    tooltip: 'bookmark'.tr,
                    icon: Icon(
                      controller.isBookmarked(hadith.id)
                          ? Icons.bookmark_rounded
                          : Icons.bookmark_border_rounded,
                      color: controller.isBookmarked(hadith.id)
                          ? context.colors.primary
                          : context.colors.onSurfaceVariant,
                      size: 22,
                    ),
                    onPressed: () =>
                        controller.toggleBookmark(hadith, categoryId),
                  ),
                ),
              ],
            ),
          ),

          // Arabic Text
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
            color: context.colors.surfaceContainerHigh,
            child: Text(
              hadith.arabic,
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 22,
                fontFamily: AppFonts.quran,
                height: 1.8,
                color: context.colors.primary,
              ),
            ),
          ),

          // Bangla Translation
          Padding(
            padding: const EdgeInsets.all(20),
            child: Text(
              hadith.bangla,
              textDirection: TextDirection.ltr,
              style: const TextStyle(fontSize: 16, height: 1.5),
            ),
          ),

          // Footer with Reference and Actions
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 15),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    hadith.reference,
                    style: TextStyle(
                      color: context.colors.onSurfaceVariant,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                _buildActionButton(Icons.copy_rounded, 'copy'.tr, () {
                  Clipboard.setData(
                    ClipboardData(
                      text:
                          '${hadith.bangla}\n\n${'reference'.tr}: ${hadith.reference}',
                    ),
                  );
                  Get.snackbar(
                    'success'.tr,
                    'hadith_copied'.tr,
                    snackPosition: SnackPosition.BOTTOM,
                  );
                }),
                _buildActionButton(Icons.share_rounded, 'share'.tr, () {
                  _shareHadith(hadith);
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton(IconData icon, String label, VoidCallback onTap) {
    return IconButton(
      tooltip: label,
      onPressed: onTap,
      icon: Icon(icon, color: context.colors.primary, size: 18),
    );
  }
}
