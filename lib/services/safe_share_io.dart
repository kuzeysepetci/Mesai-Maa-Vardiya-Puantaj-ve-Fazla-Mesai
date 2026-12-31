import 'dart:io';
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
    final safeName = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final tempDir = Directory.systemTemp;
    final outFile = File('${tempDir.path}${Platform.pathSeparator}$safeName');
    await outFile.writeAsBytes(bytes, flush: true);

    final result = await SharePlus.instance.share(
      ShareParams(
        files: [XFile(outFile.path, mimeType: mimeType, name: safeName)],
        text: text,
        subject: subject ?? safeName,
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
      message: '$fileName başarıyla paylaşıldı.',
    );
  } catch (_) {
    try {
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile.fromData(bytes, mimeType: mimeType, name: fileName)],
          text: text,
          subject: subject ?? fileName,
        ),
      );
      return (
        shared: true,
        dismissed: false,
        message: '$fileName paylaşıma aktarıldı.',
      );
    } catch (_) {
      return (
        shared: false,
        dismissed: false,
        message: 'Paylaşım uygulaması bulunamadı veya işlem tamamlanamadı.',
      );
    }
  }
}
