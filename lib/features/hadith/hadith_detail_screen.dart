import 'package:flutter/material.dart';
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
    String shareText =
        "আজকের হাদিস:\n\n"
        "${hadith.arabic}\n\n"
        "${hadith.bangla}\n\n"
        "রেফারেন্স: ${hadith.reference}\n\n"
        "ডাউনলোড করুন আমার ইসলাম অ্যাপ: https://play.google.com/store/apps/details?id=com.amarislam";
    SharePlus.instance.share(ShareParams(text: shareText));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Colors.black,
          ),
          onPressed: () => Get.back(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_rounded, color: Colors.black),
            onPressed: _shareHadith,
          ),
          Obx(
            () => IconButton(
              icon: Icon(
                controller.isBookmarked(hadith.id)
                    ? Icons.bookmark_rounded
                    : Icons.bookmark_border_rounded,
                color: controller.isBookmarked(hadith.id)
                    ? const Color(0xFF2E7D32)
                    : Colors.black,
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
                  color: const Color(0xFFE8F5E9),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Text(
                  hadith.narrator,
                  style: const TextStyle(
                    color: Color(0xFF2E7D32),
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
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 28,
                height: 1.8,
                fontFamily:
                    'Amiri', // Adjust if you have a specific Arabic font
                color: Color(0xFF1B5E20),
                fontWeight: FontWeight.w500,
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
                    color: const Color(0xFF2E7D32),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 10),
                const Text(
                  "অনুবাদ",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 15),

            // Bangla Translation
            Text(
              hadith.bangla,
              style: const TextStyle(
                fontSize: 18,
                height: 1.6,
                color: Colors.black,
              ),
            ),
            const SizedBox(height: 40),

            // Explanation (if available)
            if (hadith.explanation != null) ...[
              const Text(
                "সংক্ষিপ্ত ব্যাখ্যা",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 15),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.grey.shade100),
                ),
                child: Text(
                  hadith.explanation!,
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.6,
                    color: Colors.grey.shade700,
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
                gradient: LinearGradient(
                  colors: [Colors.grey.shade100, Colors.white],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    color: Color(0xFF2E7D32),
                  ),
                  const SizedBox(width: 15),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "রেফারেন্স",
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        hadith.reference,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),

            // Bottom Actions
            ElevatedButton.icon(
              onPressed: () {
                Clipboard.setData(
                  ClipboardData(
                    text:
                        "${hadith.arabic}\n\n${hadith.bangla}\n\nরেফারেন্স: ${hadith.reference}",
                  ),
                );
                Get.snackbar(
                  "সফল",
                  "হাদিস কপি করা হয়েছে",
                  snackPosition: SnackPosition.BOTTOM,
                  backgroundColor: Colors.white,
                  colorText: Colors.black,
                  icon: const Icon(Icons.check_circle, color: Colors.green),
                );
              },
              icon: const Icon(Icons.copy_all_rounded),
              label: const Text("পুরো হাদিস কপি করুন"),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2E7D32),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                elevation: 0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
