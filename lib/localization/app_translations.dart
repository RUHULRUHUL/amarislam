import 'package:amarislam/localization/ar.dart';
import 'package:amarislam/localization/bn.dart';
import 'package:amarislam/localization/en.dart';
import 'package:get/get.dart';

/// All interface text. Add a key to every file; a test checks they match.
class AppTranslations extends Translations {
  @override
  Map<String, Map<String, String>> get keys => {'en': en, 'bn': bn, 'ar': ar};
}
