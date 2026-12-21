import 'package:amarislam/app/coming_soon_screen.dart';
import 'package:amarislam/core/widgets/state_views.dart';
import 'package:amarislam/features/content/content_item_screen.dart';
import 'package:amarislam/features/content/content_list_screen.dart';
import 'package:amarislam/features/content/content_repository.dart';
import 'package:amarislam/features/content/synced_hadiths.dart';
import 'package:amarislam/features/explore/video_screen.dart';
import 'package:amarislam/features/hadith/hadith_controller.dart';
import 'package:amarislam/features/hadith/hadith_list_screen.dart';
import 'package:amarislam/features/quran/quran_controller.dart';
import 'package:amarislam/features/quran/surah_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Turns path parameters into the objects the screens need.
class SurahRouteScreen extends StatefulWidget {
  const SurahRouteScreen({super.key});

  @override
  State<SurahRouteScreen> createState() => _SurahRouteScreenState();
}

class _SurahRouteScreenState extends State<SurahRouteScreen> {
  // Read once: Get.parameters changes when another route is pushed.
  final int? number = int.tryParse(Get.parameters['surah'] ?? '');
  final int? ayah = int.tryParse(Get.parameters['ayah'] ?? '');
  final QuranController controller = Get.find<QuranController>();

  @override
  Widget build(BuildContext context) => Obx(() {
    if (controller.isLoading.value) {
      return const Scaffold(body: LoadingView());
    }
    final surah = controller.allSurahs.firstWhereOrNull(
      (s) => s.number == number,
    );
    return surah == null
        ? const ComingSoonScreen()
        : SurahDetailScreen(surah: surah, initialAyah: ayah);
  });
}

class HadithCategoryRouteScreen extends StatefulWidget {
  const HadithCategoryRouteScreen({super.key});

  @override
  State<HadithCategoryRouteScreen> createState() =>
      _HadithCategoryRouteScreenState();
}

class _HadithCategoryRouteScreenState extends State<HadithCategoryRouteScreen> {
  final String id = Get.parameters['categoryId'] ?? '';
  final HadithController controller = Get.find<HadithController>();

  String? _title() =>
      controller.dailyLifeCategories
          .firstWhereOrNull((c) => c.id == id)
          ?.title ??
      controller.hadithBooks.firstWhereOrNull((b) => b.id == id)?.title;

  @override
  Widget build(BuildContext context) => Obx(() {
    final title = _title();
    if (title != null) {
      return HadithListScreen(categoryId: id, title: title);
    }
    final loaded =
        controller.dailyLifeCategories.isNotEmpty ||
        controller.hadithBooks.isNotEmpty;
    return loaded
        ? const ComingSoonScreen()
        : const Scaffold(body: LoadingView());
  });
}

class VideoRouteScreen extends StatefulWidget {
  const VideoRouteScreen({super.key});

  @override
  State<VideoRouteScreen> createState() => _VideoRouteScreenState();
}

class _VideoRouteScreenState extends State<VideoRouteScreen> {
  final String id = Get.parameters['video'] ?? '';

  @override
  Widget build(BuildContext context) => VideoScreen(id: id);
}

class ContentRouteScreen extends StatefulWidget {
  const ContentRouteScreen({super.key});

  @override
  State<ContentRouteScreen> createState() => _ContentRouteScreenState();
}

class _ContentRouteScreenState extends State<ContentRouteScreen> {
  final String module = Get.parameters['module'] ?? '';
  final String? item = Get.parameters['item'];

  @override
  Widget build(BuildContext context) {
    if (!ContentRepository.modules.contains(module) &&
        module != SyncedHadiths.module) {
      return const ComingSoonScreen();
    }
    return item == null
        ? ContentListScreen(module: module)
        : ContentItemScreen(module: module, id: item!);
  }
}
