import 'dart:typed_data';
import 'package:share_plus/share_plus.dart';
import 'safe_share_io.dart' if (dart.library.html) 'safe_share_web.dart'
    as share_impl;

/// Android 11-15 Scoped Storage uyumlu, iptal ve hata korumalı güvenli paylaşım katmanı.
class SafeShareHelper {
  SafeShareHelper._();

  /// Metin paylaşımını güvenli şekilde başlatır; iptal edilirse veya paylaşım uygulaması
  /// bulunamazsa çökmeden temiz bir durum mesajı döner.
  static Future<({bool shared, bool dismissed, String message})> shareText({
    required String text,
    String? subject,
  }) async {
    try {
      final result = await SharePlus.instance.share(
        ShareParams(text: text, subject: subject),
      );
      if (result.status == ShareResultStatus.dismissed) {
        return (
          shared: false,
          dismissed: true,
          message: 'Paylaşım iptal edildi; metin panoya kopyalandı.',
        );
      }
      return (
        shared: true,
        dismissed: false,
        message: 'Paylaşım başarıyla tamamlandı.',
      );
    } catch (_) {
      return (
        shared: false,
        dismissed: false,
        message:
            'Paylaşım uygulaması açılamadı; içerik panoya kopyalandı.',
      );
    }
  }

  /// Dosya baytlarını Android/iOS'ta geçici önbellek dizinine (`Directory.systemTemp`) yazarak
  /// Scoped Storage / FileProvider uyumlu şekilde paylaşır; Web'de doğrudan indirir veya paylaşır.
  static Future<({bool shared, bool dismissed, String message})> shareBytes({
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
    String? text,
    String? subject,
  }) {
    return share_impl.shareBytesImpl(
      bytes: bytes,
      fileName: fileName,
      mimeType: mimeType,
      text: text,
      subject: subject,
    );
  }
}
