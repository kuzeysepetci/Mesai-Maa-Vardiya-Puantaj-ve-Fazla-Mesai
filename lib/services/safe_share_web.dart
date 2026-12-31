import 'dart:typed_data';
import 'package:share_plus/share_plus.dart';

Future<({bool shared, bool dismissed, String message})> shareBytesImpl({
  required Uint8List bytes,
  required String fileName,
  required String mimeType,
  String? text,
  String? subject,
}) async {
  try {
    final result = await SharePlus.instance.share(
      ShareParams(
        files: [XFile.fromData(bytes, mimeType: mimeType, name: fileName)],
        text: text,
        subject: subject ?? fileName,
      ),
    );
    if (result.status == ShareResultStatus.dismissed) {
      return (
        shared: false,
        dismissed: true,
        message: 'Paylaşım penceresi kapatıldı.',
      );
    }
    return (
      shared: true,
      dismissed: false,
      message: '$fileName paylaşıma hazır.',
    );
  } catch (_) {
    return (
      shared: false,
      dismissed: false,
      message: 'Tarayıcı paylaşım penceresi açılamadı; dosya indirildi.',
    );
  }
}
