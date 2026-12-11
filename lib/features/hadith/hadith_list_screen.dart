import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';
import 'package:amarislam/features/hadith/hadith_controller.dart';
import 'package:amarislam/features/hadith/hadith_detail_screen.dart';
import 'package:amarislam/features/hadith/models/hadith_model.dart';

class HadithListScreen extends StatelessWidget {
  final String categoryId;
  final String title;

  HadithListScreen({super.key, required this.categoryId, required this.title});

  final HadithController controller = Get.find<HadithController>();

  void _shareHadith(HadithModel hadith) {
    String shareText =
        "${hadith.arabic}\n\n"
        "${hadith.bangla}\n\n"
        "রেফারেন্স: ${hadith.reference}\n\n"
        "ডাউনলোড করুন আমার ইসলাম অ্যাপ: https://play.google.com/store/apps/details?id=com.amarislam";
    SharePlus.instance.share(ShareParams(text: shareText));
  }

  @override
  Widget build(BuildContext context) {
    controller.loadHadithsByCategory(categoryId);

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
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
        title: Text(
          title,
          style: const TextStyle(
            color: Colors.black,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(
            child: CircularProgressIndicator(color: Color(0xFF2E7D32)),
          );
        }

        if (controller.categoryHadiths.isEmpty) {
          return const Center(child: Text("কোন হাদিস পাওয়া যায়নি।"));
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
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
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
                  backgroundColor: const Color(0xFFE8F5E9),
                  child: Text(
                    index.toString(),
                    style: const TextStyle(
                      color: Color(0xFF2E7D32),
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  hadith.narrator,
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const Spacer(),
                Obx(
                  () => IconButton(
                    icon: Icon(
                      controller.isBookmarked(hadith.id)
                          ? Icons.bookmark_rounded
                          : Icons.bookmark_border_rounded,
                      color: controller.isBookmarked(hadith.id)
                          ? const Color(0xFF2E7D32)
                          : Colors.grey,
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
            color: const Color(0xFFF1F8E9).withValues(alpha: 0.5),
            child: Text(
              hadith.arabic,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 22,
                fontFamily:
                    'Amiri', // Assuming you might add this font or a similar Arabic one
                height: 1.8,
                color: Color(0xFF1B5E20),
              ),
            ),
          ),

          // Bangla Translation
          Padding(
            padding: const EdgeInsets.all(20),
            child: Text(
              hadith.bangla,
              style: const TextStyle(
                fontSize: 16,
                color: Colors.black87,
                height: 1.5,
              ),
            ),
          ),

          // Footer with Reference and Actions
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 15),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    hadith.reference,
                    style: TextStyle(
                      color: Colors.grey.shade700,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Row(
                  children: [
                    _buildActionButton(Icons.copy_rounded, () {
                      Clipboard.setData(
                        ClipboardData(
                          text:
                              "${hadith.bangla}\n\nরেফারেন্স: ${hadith.reference}",
                        ),
                      );
                      Get.snackbar(
                        "সফল",
                        "হাদিস কপি করা হয়েছে",
                        snackPosition: SnackPosition.BOTTOM,
                      );
                    }),
                    const SizedBox(width: 10),
                    _buildActionButton(Icons.share_rounded, () {
                      _shareHadith(hadith);
                    }),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton(IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: const Color(0xFF2E7D32).withValues(alpha: 0.05),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: const Color(0xFF2E7D32), size: 18),
      ),
    );
  }
}
