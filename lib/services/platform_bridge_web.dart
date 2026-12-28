import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';
import 'package:web/web.dart' as web;

@JS('eval')
external JSAny? _jsEval(JSString script);

bool get supportsSystemNotifications {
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
    // Web Audio API ile zarif çift tonlu Revolut/Apple Pay onay sesi (harici ses dosyası gerektirmez)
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
