import 'package:flutter/services.dart';

bool get supportsSystemNotifications => true;

String get notificationPermissionStatus => 'granted';

Future<bool> requestNotificationPermission() async => true;

Future<bool> sendSystemNotification({
  required String title,
  required String body,
  bool playChime = true,
}) async {
  if (playChime) {
    SystemSound.play(SystemSoundType.alert);
  }
  return false; // Yerel masaüstü/test ortamında uygulama içi Dynamic Island bildirimi devreye girer
}

void playFintechChime() {
  SystemSound.play(SystemSoundType.click);
}

bool downloadBytesAsFile({
  required Uint8List bytes,
  required String fileName,
  required String mimeType,
}) {
  return false;
}

Future<String?> pickJsonFileContent() async => null;
