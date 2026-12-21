import 'package:amarislam/app/app.dart';
import 'package:amarislam/app/bindings.dart';
import 'package:amarislam/core/app_log.dart';
import 'package:amarislam/core/error_handler.dart';
import 'package:amarislam/core/firebase_service.dart';
import 'package:amarislam/notifications/reminder_service.dart';
import 'package:amarislam/storage/hive_helper.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:get/get.dart';
import 'package:just_audio_background/just_audio_background.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  installErrorHandlers();
  _registerLicenses();
  await _setUpAudio();
  await FirebaseService.init();
  await HiveHelper().init();
  await initializeDateFormatting();
  DependencyInjection().dependencies();
  runApp(const MyApp());
  // After the first frame, so the reminder texts can be translated.
  WidgetsBinding.instance.addPostFrameCallback(
    (_) => Get.find<ReminderService>().start(),
  );
}

/// Background playback with a media notification, and audio focus rules
/// suited to recitation (pause on calls, resume rules, headphones removed).
Future<void> _setUpAudio() async {
  try {
    await JustAudioBackground.init(
      androidNotificationChannelId: 'com.bugbd.amarislam.recitation',
      androidNotificationChannelName: 'Quran recitation',
      androidNotificationOngoing: true,
    );
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.speech());
  } catch (e) {
    // The app must still open; only background audio is affected.
    AppLog.error('audio_setup', e);
  }
}

void _registerLicenses() {
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'Quran text (Tanzil)',
    ], await rootBundle.loadString('assets/quran/LICENSE-tanzil.txt'));
    for (final name in ['amiri', 'hindsiliguri', 'poppins']) {
      yield LicenseEntryWithLineBreaks([
        name,
      ], await rootBundle.loadString('assets/fonts/OFL-$name.txt'));
    }
  });
}
