import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';
import 'package:web/web.dart' as web;

@JS('eval')
external JSAny? _jsEval(JSString script);

bool _pwaListenerRegistered = false;

void _ensurePwaInstallHook() {
  if (_pwaListenerRegistered) return;
  _pwaListenerRegistered = true;
  try {
    _jsEval('''
      (function() {
        if (window.__mesaiPwaHooked) return;
        window.__mesaiPwaHooked = true;
        window.addEventListener('beforeinstallprompt', function(e) {
          e.preventDefault();
          window.__mesaiDeferredPwaPrompt = e;
        });
      })();
    '''
        .toJS);
  } catch (_) {}
}

bool get supportsSystemNotifications {
  _ensurePwaInstallHook();
  try {
    final res = _jsEval(('typeof Notification !== "undefined"').toJS);
    return res == true.toJS;
  } catch (_) {
    return false;
  }
}

String get notificationPermissionStatus {
  try {
    if (!supportsSystemNotifications) return 'unsupported';
    return web.Notification.permission;
  } catch (_) {
    return 'default';
  }
}

Future<bool> requestNotificationPermission() async {
  try {
    if (!supportsSystemNotifications) return false;
    if (web.Notification.permission == 'granted') return true;
    final permJs = await web.Notification.requestPermission().toDart;
    return permJs.toDart == 'granted';
  } catch (_) {
    return false;
  }
}

void playFintechChime() {
  try {
    _jsEval('''
      (function() {
        try {
          var AudioCtx = window.AudioContext || window.webkitAudioContext;
          if (!AudioCtx) return;
          var ctx = new AudioCtx();
          var now = ctx.currentTime;
          var notes = [587.33, 880.0];
          notes.forEach(function(freq, idx) {
            var osc = ctx.createOscillator();
            var gain = ctx.createGain();
            osc.type = 'sine';
            osc.frequency.setValueAtTime(freq, now + idx * 0.11);
            gain.gain.setValueAtTime(0.001, now + idx * 0.11);
            gain.gain.exponentialRampToValueAtTime(0.14, now + idx * 0.11 + 0.02);
            gain.gain.exponentialRampToValueAtTime(0.0001, now + idx * 0.11 + 0.32);
            osc.connect(gain);
            gain.connect(ctx.destination);
            osc.start(now + idx * 0.11);
            osc.stop(now + idx * 0.11 + 0.34);
          });
        } catch(e) {}
      })();
    '''
        .toJS);
  } catch (_) {}
}

Future<bool> sendSystemNotification({
  required String title,
  required String body,
  bool playChime = true,
}) async {
  if (playChime) {
    playFintechChime();
  }
  try {
    if (!supportsSystemNotifications) return false;
    if (web.Notification.permission != 'granted') {
      final granted = await requestNotificationPermission();
      if (!granted) return false;
    }
    web.Notification(
      title,
      web.NotificationOptions(
        body: body,
        icon: 'icons/Icon-192.png',
      ),
    );
    return true;
  } catch (_) {
    return false;
  }
}

bool downloadBytesAsFile({
  required Uint8List bytes,
  required String fileName,
  required String mimeType,
}) {
  try {
    final b64 = base64Encode(bytes);
    final dataUrl = 'data:$mimeType;base64,$b64';
    final anchor =
        web.document.createElement('a') as web.HTMLAnchorElement;
    anchor.href = dataUrl;
    anchor.download = fileName;
    anchor.style.display = 'none';
    web.document.body?.appendChild(anchor);
    anchor.click();
    anchor.remove();
    return true;
  } catch (_) {
    return false;
  }
}

Future<String?> pickJsonFileContent() async {
  final completer = Completer<String?>();
  try {
    final input =
        web.document.createElement('input') as web.HTMLInputElement;
    input.type = 'file';
    input.accept = '.json,application/json';
    input.style.display = 'none';
    web.document.body?.appendChild(input);

    input.onchange = ((web.Event _) {
      final files = input.files;
      if (files == null || files.length == 0) {
        input.remove();
        if (!completer.isCompleted) completer.complete(null);
        return;
      }
      final file = files.item(0);
      if (file == null) {
        input.remove();
        if (!completer.isCompleted) completer.complete(null);
        return;
      }
      final reader = web.FileReader();
      reader.onload = ((web.Event _) {
        final res = reader.result;
        input.remove();
        if (!completer.isCompleted) {
          completer.complete((res as JSString?)?.toDart);
        }
      }).toJS;
      reader.onerror = ((web.Event _) {
        input.remove();
        if (!completer.isCompleted) completer.complete(null);
      }).toJS;
      reader.readAsText(file);
    }).toJS;

    input.click();
  } catch (_) {
    if (!completer.isCompleted) completer.complete(null);
  }
  return completer.future;
}

Future<({
  String fileName,
  Uint8List bytes,
  String recognizedText,
  bool usedLiveOcrEngine,
})?> pickImageAndRunScheduleOcr({bool fromCamera = false}) async {
  final dataCompleter = Completer<(String, String)?>();
  try {
    final input =
        web.document.createElement('input') as web.HTMLInputElement;
    input.type = 'file';
    input.accept = 'image/*';
    if (fromCamera) {
      input.setAttribute('capture', 'environment');
    }
    input.style.display = 'none';
    web.document.body?.appendChild(input);

    input.onchange = ((web.Event _) {
      final files = input.files;
      if (files == null || files.length == 0) {
        input.remove();
        if (!dataCompleter.isCompleted) dataCompleter.complete(null);
        return;
      }
      final file = files.item(0);
      if (file == null) {
        input.remove();
        if (!dataCompleter.isCompleted) dataCompleter.complete(null);
        return;
      }
      final fname = file.name;
      final reader = web.FileReader();
      reader.onload = ((web.Event _) {
        final res = (reader.result as JSString?)?.toDart;
        input.remove();
        if (!dataCompleter.isCompleted) {
          dataCompleter.complete(res != null ? (fname, res) : null);
        }
      }).toJS;
      reader.onerror = ((web.Event _) {
        input.remove();
        if (!dataCompleter.isCompleted) dataCompleter.complete(null);
      }).toJS;
      reader.readAsDataURL(file);
    }).toJS;

    input.click();
  } catch (_) {
    if (!dataCompleter.isCompleted) dataCompleter.complete(null);
  }

  final picked = await dataCompleter.future;
  if (picked == null) return null;
  final (fileName, dataUrl) = picked;

  final commaIdx = dataUrl.indexOf(',');
  if (commaIdx < 0) return null;
  final bytes = base64Decode(dataUrl.substring(commaIdx + 1));

  // Tarayıcı içinde Tesseract.js OCR motorunu çalıştır (9 sn zaman aşımı korumalı)
  String ocrText = '';
  bool liveEngineUsed = false;
  try {
    final safeDataUrlJson = jsonEncode(dataUrl);
    final promiseAny = _jsEval('''
      (async function() {
        try {
          if (!window.Tesseract) {
            await new Promise(function(resolve, reject) {
              var s = document.createElement('script');
              s.src = 'https://cdn.jsdelivr.net/npm/tesseract.js@5/dist/tesseract.min.js';
              s.onload = resolve;
              s.onerror = reject;
              document.head.appendChild(s);
            });
          }
          var res = await window.Tesseract.recognize($safeDataUrlJson, 'tur+eng');
          return (res && res.data && res.data.text) ? String(res.data.text) : '';
        } catch (err) {
          return '';
        }
      })()
    '''
        .toJS);

    if (promiseAny != null) {
      final jsRes = await (promiseAny as JSPromise<JSString>)
          .toDart
          .timeout(const Duration(seconds: 9));
      ocrText = jsRes.toDart.trim();
      if (ocrText.isNotEmpty) {
        liveEngineUsed = true;
      }
    }
  } catch (_) {}

  if (ocrText.isEmpty) {
    // Çevrimdışı veya düşük kontrastlı görselde dosya adından ipucu çıkar
    final lower = fileName.toLowerCase();
    if (lower.contains('nobet') || lower.contains('hastane') || lower.contains('24')) {
      ocrText = '24 İ İ 24 İ İ 24 İ İ';
    } else {
      ocrText = 'G G A A N N İ İ';
    }
  }

  return (
    fileName: fileName,
    bytes: bytes,
    recognizedText: ocrText,
    usedLiveOcrEngine: liveEngineUsed,
  );
}

Future<bool> triggerPwaHomeScreenInstall() async {
  _ensurePwaInstallHook();
  try {
    final res = _jsEval('''
      (function() {
        if (window.__mesaiDeferredPwaPrompt) {
          window.__mesaiDeferredPwaPrompt.prompt();
          return true;
        }
        return false;
      })()
    '''
        .toJS);
    return res == true.toJS;
  } catch (_) {
    return false;
  }
}

Future<({bool saved, String message})> saveBytesToDevice({
  required Uint8List bytes,
  required String fileName,
  required String mimeType,
}) async {
  final ok = downloadBytesAsFile(
    bytes: bytes,
    fileName: fileName,
    mimeType: mimeType,
  );
  return (
    saved: ok,
    message: ok
        ? '$fileName cihazınıza indirildi.'
        : 'Dosya indirilemedi; paylaşımı deneyin.',
  );
}

Future<bool> openPlayStoreReview() async {
  try {
    web.window.open(
      'https://play.google.com/store/apps/details?id=com.mesaimaas.mesai_maas_2027',
      '_blank',
    );
    return true;
  } catch (_) {
    return false;
  }
}

Future<void> syncAndroidHomeWidget({
  required String title,
  required String subtitle,
}) async {}
