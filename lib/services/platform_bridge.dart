import 'dart:typed_data';
import 'platform_bridge_stub.dart'
    if (dart.library.js_interop) 'platform_bridge_web.dart' as impl;

class PlatformBridge {
  static bool get supportsSystemNotifications =>
      impl.supportsSystemNotifications;

  static String get notificationPermissionStatus =>
      impl.notificationPermissionStatus;

  static Future<bool> requestNotificationPermission() =>
      impl.requestNotificationPermission();

  static Future<bool> sendSystemNotification({
    required String title,
    required String body,
    bool playChime = true,
  }) =>
      impl.sendSystemNotification(
        title: title,
        body: body,
        playChime: playChime,
      );

  static void playFintechChime() => impl.playFintechChime();

  static bool downloadBytesAsFile({
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
  }) =>
      impl.downloadBytesAsFile(
        bytes: bytes,
        fileName: fileName,
        mimeType: mimeType,
      );

  static Future<String?> pickJsonFileContent() => impl.pickJsonFileContent();
}
