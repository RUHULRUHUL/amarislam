import 'package:flutter/material.dart';
import 'package:amarislam/core/constants/app_info.dart';
import 'package:amarislam/theme/app_fonts.dart';
import 'package:amarislam/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';
import 'package:amarislam/features/hadith/hadith_controller.dart';
import 'package:amarislam/features/hadith/models/hadith_model.dart';

class HadithDetailScreen extends StatelessWidget {
  final HadithModel hadith;
  final String categoryId;

  HadithDetailScreen({
    super.key,
    required this.hadith,
    this.categoryId = "daily_hadith",
  });

  final HadithController controller = Get.find<HadithController>();

  void _shareHadith() {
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
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: 'share'.tr,
            icon: const Icon(Icons.share_rounded),
            onPressed: _shareHadith,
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
                    : context.colors.onSurface,
              ),
              onPressed: () => controller.toggleBookmark(hadith, categoryId),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Narrator Info
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: context.colors.primaryContainer,
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Text(
                  hadith.narrator,
                  style: TextStyle(
                    color: context.colors.onPrimaryContainer,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 30),

            // Arabic Text
            Text(
              hadith.arabic,
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 28,
                height: 1.8,
                fontFamily: AppFonts.quran,
                color: context.colors.primary,
              ),
            ),
            const SizedBox(height: 40),

            // Translation Header
            Row(
              children: [
                Container(
                  width: 4,
                  height: 20,
                  decoration: BoxDecoration(
                    color: context.colors.primary,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  'translation'.tr,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 15),

            // Bangla Translation
            Text(
              hadith.bangla,
              textDirection: TextDirection.ltr,
              style: const TextStyle(fontSize: 18, height: 1.6),
            ),
            const SizedBox(height: 40),

            // Explanation (if available)
            if (hadith.explanation != null) ...[
              Text(
                'explanation'.tr,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 15),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: context.colors.surfaceContainer,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  hadith.explanation!,
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.6,
                    color: context.colors.onSurfaceVariant,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
              const SizedBox(height: 40),
            ],

            // Reference Section
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: context.colors.surfaceContainer,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    color: context.colors.primary,
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'reference'.tr,
                          style: TextStyle(
                            fontSize: 12,
                            color: context.colors.onSurfaceVariant,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          hadith.reference,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),

            // Bottom Actions
            FilledButton.icon(
              onPressed: () {
                Clipboard.setData(
                  ClipboardData(
                    text:
                        '${hadith.arabic}\n\n${hadith.bangla}\n\n${'reference'.tr}: ${hadith.reference}',
                  ),
                );
                Get.snackbar(
                  'success'.tr,
                  'hadith_copied'.tr,
                  snackPosition: SnackPosition.BOTTOM,
                );
              },
              icon: const Icon(Icons.copy_all_rounded),
              label: Text('copy_hadith'.tr),
            ),
          ],
        ),
      ),
    );
  }
}
