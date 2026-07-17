import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';

class PermissionService {

  static Future<bool> areAllPermissionsGranted() async {
    // Camera
    if (!await Permission.camera.isGranted) return false;

    // Microphone
    if (!await Permission.microphone.isGranted) return false;

    // Notifications (Android 13+ / iOS)
    if (Platform.isAndroid || Platform.isIOS) {
      if (!await Permission.notification.isGranted) return false;
    }

    // Storage / Files
    if (Platform.isAndroid) {
      // Android 13+ uses media permissions
      final sdk = await _androidSdk();

      if (sdk >= 33) {
        if (!await Permission.photos.isGranted &&
            !await Permission.videos.isGranted &&
            !await Permission.audio.isGranted) {
          return false;
        }
      } else {
        if (!await Permission.storage.isGranted) return false;
      }
    }

    return true;
  }

  static Future<void> requestAllPermissions() async {
    if (Platform.isAndroid) {
      final sdk = await _androidSdk();

      await Permission.camera.request();
      await Permission.microphone.request();
      await Permission.notification.request();

      if (sdk >= 33) {
        await [
          Permission.photos,
          Permission.videos,
          Permission.audio,
        ].request();
      } else {
        await Permission.storage.request();
      }
    }

    if (Platform.isIOS) {
      await [
        Permission.camera,
        Permission.microphone,
        Permission.notification,
        Permission.photos,
      ].request();
    }
  }

  static Future<int> _androidSdk() async {
    return int.parse((await DeviceInfoPlugin().androidInfo).version.sdkInt.toString());
  }
}
