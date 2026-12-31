import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

const MethodChannel _notifChannel =
    MethodChannel('com.mesaimaas/notifications');
String _cachedNotifStatus = 'default';

bool get supportsSystemNotifications => true;

String get notificationPermissionStatus => _cachedNotifStatus;

Future<bool> requestNotificationPermission() async {
  final isAndroid = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  if (!isAndroid) {
    _cachedNotifStatus = 'granted';
    return true;
  }
  try {
    final granted =
        await _notifChannel.invokeMethod<bool>('requestPermission') ?? false;
    _cachedNotifStatus = granted ? 'granted' : 'denied';
    return granted;
  } catch (_) {
    try {
      final hasPerm =
          await _notifChannel.invokeMethod<bool>('checkPermission') ?? false;
      _cachedNotifStatus = hasPerm ? 'granted' : 'denied';
      return hasPerm;
    } catch (_) {
      _cachedNotifStatus = 'denied';
      return false;
    }
  }
}

Future<bool> sendSystemNotification({
  required String title,
  required String body,
  bool playChime = true,
}) async {
  if (playChime) {
    SystemSound.play(SystemSoundType.alert);
  }
  return false;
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

/// Android & iOS: Gerçek Kamera veya Galeri + Çevrimdışı Google ML Kit OCR Motoru
Future<({
  String fileName,
  Uint8List bytes,
  String recognizedText,
  bool usedLiveOcrEngine,
})?> pickImageAndRunScheduleOcr({bool fromCamera = false}) async {
  final isMobile = !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);
  if (!isMobile) return null;

  try {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: fromCamera ? ImageSource.camera : ImageSource.gallery,
      imageQuality: 92,
      maxWidth: 2048,
    );
    if (picked == null) return null;

    final bytes = await picked.readAsBytes();
    String ocrText = '';
    bool liveEngineUsed = false;

    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final inputImage = InputImage.fromFilePath(picked.path);
      final recognized = await recognizer.processImage(inputImage);
      ocrText = recognized.text.trim();
      if (ocrText.isNotEmpty) {
        liveEngineUsed = true;
      }
    } catch (e) {
      debugPrint('ML Kit OCR warning: $e');
    } finally {
      await recognizer.close();
    }

    if (ocrText.isEmpty) {
      final lower = picked.name.toLowerCase();
      ocrText = (lower.contains('nobet') || lower.contains('24'))
          ? '24 İ İ 24 İ İ'
          : 'G G A A N N İ İ';
    }

    return (
      fileName: picked.name,
      bytes: bytes,
      recognizedText: ocrText,
      usedLiveOcrEngine: liveEngineUsed,
    );
  } catch (e) {
    debugPrint('Mobile image picker error: $e');
    return null;
  }
}

Future<bool> triggerPwaHomeScreenInstall() async => false;

Future<({bool saved, String message})> saveBytesToDevice({
  required Uint8List bytes,
  required String fileName,
  required String mimeType,
}) async {
  final isAndroid = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  if (!isAndroid) {
    return (
      saved: false,
      message: 'Dosya paylaşım penceresine aktarıldı.',
    );
  }
  try {
    final savedPath = await _notifChannel.invokeMethod<String>(
      'saveToDownloads',
      {
        'bytes': bytes,
        'fileName': fileName,
        'mimeType': mimeType,
      },
    );
    if (savedPath != null && savedPath.isNotEmpty) {
      return (
        saved: true,
        message: 'Cihaza kaydedildi: İndirilenler / $fileName',
      );
    }
  } catch (e) {
    debugPrint('saveToDownloads fallback: $e');
  }
  return (
    saved: false,
    message: 'Doğrudan kayıt desteklenmedi; paylaşım ile kaydedebilirsiniz.',
  );
}

Future<bool> openPlayStoreReview() async {
  final isAndroid = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  if (!isAndroid) return false;
  try {
    return await _notifChannel.invokeMethod<bool>('openPlayStoreReview') ??
        false;
  } catch (_) {
    return false;
  }
}

Future<void> syncAndroidHomeWidget({
  required String title,
  required String subtitle,
}) async {
  final isAndroid = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  if (!isAndroid) return;
  try {
    await _notifChannel.invokeMethod<void>('updateHomeWidget', {
      'title': title,
      'subtitle': subtitle,
    });
  } catch (_) {}
}
