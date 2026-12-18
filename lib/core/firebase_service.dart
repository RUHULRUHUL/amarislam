import 'package:amarislam/core/app_log.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

/// Initialises Firebase for the running flavor.
///
/// On Android the configuration comes from the per-flavor
/// `android/app/src/<flavor>/google-services.json`, so each build connects to
/// its own Firebase project (dev/staging → amar-islam-staging, prod →
/// amar-islam-production) with no generated `firebase_options.dart` to keep in
/// sync. Initialisation is best-effort: the app must still open offline if
/// Firebase is unavailable. Returns true when Firebase is ready.
class FirebaseService {
  static bool ready = false;

  static Future<void> init() async {
    try {
      await Firebase.initializeApp();
      // Hive holds synced content, so Firestore must not cache a second copy.
      FirebaseFirestore.instance.settings = const Settings(
        persistenceEnabled: false,
      );
      ready = true;
    } catch (e) {
      ready = false;
      // The app works fully offline on bundled content; only dynamic
      // Firebase-backed features (wired from Phase 8) are affected.
      AppLog.error('firebase_init', e);
    }
  }
}
