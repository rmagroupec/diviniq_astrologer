import 'package:in_app_update/in_app_update.dart';
import 'package:flutter/foundation.dart';

/// Google Play In-App Update — IMMEDIATE (force) flow.
///
/// For this to actually trigger on a device:
/// 1. The app must be installed FROM the Play Store (internal test track,
///    closed/open testing, or production) — a sideloaded/debug APK will
///    just fail the check below and no-op. This is expected, not a bug.
/// 2. A HIGHER versionCode must already be live and rolled out to the
///    same track/region the tester is enrolled in.
/// 3. Play's servers can take a little while (sometimes minutes, rarely
///    longer) to register a freshly-published release as checkable —
///    publishing does not make it instantly detectable.
class AppUpdateService {
  /// Call this once, and AWAIT it, before letting the user proceed past
  /// your splash/gate screen. If an immediate update is available, this
  /// shows Play's own full-screen blocking UI and only returns once the
  /// user has updated (Android then restarts the app into the new
  /// version) — so simply awaiting it is enough to force the update
  /// before your normal navigation runs.
  static Future<void> checkForImmediateUpdate() async {
    try {
      final info = await InAppUpdate.checkForUpdate();

      if (info.updateAvailability == UpdateAvailability.updateAvailable &&
          info.immediateUpdateAllowed) {
        await InAppUpdate.performImmediateUpdate();
      }
    } catch (e) {
      // Expected on debug/sideloaded builds, offline, or when no update
      // is currently available on this track. Never block app startup.
      debugPrint('AppUpdateService: update check failed — $e');
    }
  }

  /// Call from didChangeAppLifecycleState(AppLifecycleState.resumed).
  /// If the user backgrounded the app while Play's immediate-update
  /// screen was showing (e.g. pressed Home), Play leaves the update
  /// "in progress" instead of cancelling it — this resumes that flow so
  /// the user isn't left stuck back in your app on the old version with
  /// no further prompt.
  static Future<void> resumeUpdateIfInProgress() async {
    try {
      final info = await InAppUpdate.checkForUpdate();
      if (info.updateAvailability ==
          UpdateAvailability.developerTriggeredUpdateInProgress) {
        await InAppUpdate.performImmediateUpdate();
      }
    } catch (e) {
      debugPrint('AppUpdateService: resume check failed — $e');
    }
  }
}