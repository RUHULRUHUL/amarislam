import 'package:amarislam/core/app_log.dart';
import 'package:amarislam/features/quran/models/surah_model.dart';
import 'package:amarislam/features/quran/quran_repository.dart';
import 'package:amarislam/features/quran/quran_search.dart';
import 'package:amarislam/localization/app_language.dart';
import 'package:amarislam/localization/formatters.dart';
import 'package:get/get.dart';

/// The surah list, Juz table and name filter.
class QuranController extends GetxController {
  final QuranRepository _repository = Get.find<QuranRepository>();

  final allSurahs = <Surah>[].obs;
  final filteredSurahs = <Surah>[].obs;
  final juzStarts = <(int, int)>[].obs;
  final isLoading = true.obs;
  final failed = false.obs;
  final query = ''.obs;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    try {
      isLoading.value = true;
      failed.value = false;
      final surahs = await _repository.surahs();
      juzStarts.assignAll((await _repository.meta()).juzStarts);
      allSurahs.assignAll(surahs);
      filterSurah(query.value);
    } catch (e) {
      AppLog.error('quran_controller', e);
      failed.value = true;
    } finally {
      isLoading.value = false;
    }
  }

  Surah? surah(int number) =>
      number >= 1 && number <= allSurahs.length ? allSurahs[number - 1] : null;

  /// Matches the name in any language, or the number in any digits.
  void filterSurah(String value) {
    query.value = value;
    final text = normalizeText(value);
    final arabic = normalizeArabic(value);
    final number = Formatters.digits(value.trim(), DigitStyle.latin);
    filteredSurahs.assignAll(
      text.isEmpty
          ? allSurahs
          : allSurahs.where(
              (s) =>
                  normalizeText(s.nameEnglish).contains(text) ||
                  normalizeText(s.nameBangla).contains(text) ||
                  (arabic.isNotEmpty &&
                      normalizeArabic(s.nameArabic).contains(arabic)) ||
                  s.searchKeywords.any(
                    (k) => normalizeText(k).contains(text),
                  ) ||
                  '${s.number}' == number,
            ),
    );
  }
}
