import 'package:amarislam/features/quran/models/surah_model.dart';
import 'package:amarislam/localization/app_language.dart';
import 'package:amarislam/localization/locale_controller.dart';

extension SurahName on Surah {
  /// The surah name in the interface language.
  String get localName => switch (l10n.language.value) {
    AppLanguage.bn => nameBangla,
    AppLanguage.ar => nameArabic,
    AppLanguage.en => nameEnglish,
  };
}
