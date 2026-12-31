import 'dart:typed_data';
import 'platform_bridge_stub.dart'
    if (dart.library.js_interop) 'platform_bridge_web.dart' as impl;

class PickedScheduleImageResult {
  final String fileName;
  final Uint8List bytes;
  final String recognizedText;
  final bool usedLiveOcrEngine;

  const PickedScheduleImageResult({
    required this.fileName,
    required this.bytes,
    required this.recognizedText,
    required this.usedLiveOcrEngine,
  });
}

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

  static Future<({
    String fileName,
    Uint8List bytes,
    String recognizedText,
    bool usedLiveOcrEngine,
  })?> pickImageAndRunScheduleOcr({bool fromCamera = false}) =>
      impl.pickImageAndRunScheduleOcr(fromCamera: fromCamera);

  static Future<bool> triggerPwaHomeScreenInstall() =>
      impl.triggerPwaHomeScreenInstall();

  static Future<({bool saved, String message})> saveBytesToDevice({
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
  }) =>
      impl.saveBytesToDevice(
        bytes: bytes,
        fileName: fileName,
        mimeType: mimeType,
      );

  static Future<bool> openPlayStoreReview() => impl.openPlayStoreReview();

  static Future<void> syncAndroidHomeWidget({
    required String title,
    required String subtitle,
  }) =>
      impl.syncAndroidHomeWidget(title: title, subtitle: subtitle);
}
