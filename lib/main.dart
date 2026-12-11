import 'package:amarislam/app/app.dart';
import 'package:amarislam/app/bindings.dart';
import 'package:amarislam/core/error_handler.dart';
import 'package:amarislam/storage/hive_helper.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  installErrorHandlers();
  _registerFontLicenses();
  await HiveHelper().init();
  await initializeDateFormatting();
  DependencyInjection().dependencies();
  runApp(const MyApp());
}

void _registerFontLicenses() {
  LicenseRegistry.addLicense(() async* {
    for (final name in ['amiri', 'hindsiliguri', 'poppins']) {
      yield LicenseEntryWithLineBreaks([
        name,
      ], await rootBundle.loadString('assets/fonts/OFL-$name.txt'));
    }
  });
}
