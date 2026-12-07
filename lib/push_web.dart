import 'dart:async';
import 'dart:html' as html;

import 'package:flutter/material.dart';

// ===================== push (web) =====================
// Web reality: no FCM/service-worker push here — orders refresh by polling
// (orders.dart), and the poll rings this alarm for arrivals. Browsers only
// allow audio and notification permission after a user gesture, so the first
// tap anywhere warms the sound and asks for permission. When the tab is open,
// the alarm loops loudly; when hidden, a browser notification pops too. A
// locked phone or a closed browser cannot ring — that stays the APK's job.

final navKey = GlobalKey<NavigatorState>();
final orderEvents = StreamController<void>.broadcast();
final ringingOrders = <String>{};

html.AudioElement? _el;
html.AudioElement _player() => _el ??= html.AudioElement('assets/assets/order_alarm.mp3')
  ..preload = 'auto'
  ..loop = true;

bool _permAsked = false;

// Same stable per-order id as the native build.
int notifIdFor(String? orderId) {
  if (orderId == null || orderId.isEmpty) return 424242;
  var h = 0x811c9dc5;
  for (final c in orderId.codeUnits) {
    h ^= c;
    h = (h * 0x01000193) & 0x7fffffff;
  }
  return h;
}

Future<void> setupPush() async {
  // Warm the audio element (some browsers cache it after the first fetch).
  _player();
  html.window.addEventListener('pointerdown', (_) {
    // Muted play+pause inside a real gesture unlocks later loud playback.
    final a = _player();
    a.muted = true;
    a.play().then((_) {
      a.pause();
      a.currentTime = 0;
      a.muted = false;
    }).catchError((_) {});
    if (!_permAsked && html.Notification.supported) {
      _permAsked = true;
      if (html.Notification.permission == 'default') {
        html.Notification.requestPermission();
      }
    }
  });
}

Future<bool> notifPermGranted() async =>
    html.Notification.supported && html.Notification.permission == 'granted';

Future<void> requestNotifPerm() async {
  if (html.Notification.supported) {
    _permAsked = true;
    await html.Notification.requestPermission();
  }
}

String fcmConfigLine() => 'نسخة المتصفح — الطلبات بتتحدث تلقائيًا';

List<List<String>> fcmDiagRows() => [
      ['الحالة', 'نسخة المتصفح'],
      ['التفاصيل', 'الطلبات بتتحدث تلقائيًا، والإنذار بيرن وهي الصفحة مفتوحة'],
    ];

Future<void> registerPushToken({bool manual = false}) async {}

Future<void> unregisterPushToken() async {}

Future<void> setPushStatus(String s) async {}

Future<void> ringOrderAlarm(String title, String body,
    {int id = 424242, int repeats = 15, String payload = ''}) async {
  ringingOrders.add(payload.isNotEmpty ? payload : '$id');
  try {
    await _player().play();
  } catch (_) {
    // No user gesture yet: the browser blocked sound; the notification path
    // below may still alert, and the next poll retries the ring.
  }
  if (html.Notification.supported &&
      html.Notification.permission == 'granted' &&
      html.document.hidden == true) {
    final n = html.Notification(title,
        body: body, tag: 'sahaba-order-$payload', icon: 'icons/Icon-192.png');
    n.onClick.listen((_) => n.close());
  }
  orderEvents.add(null);
}

Future<void> stopOrderAlarm() async {
  ringingOrders.clear();
  _el?.pause();
}

// Stops the alarm for ONE order only; other new orders keep ringing.
Future<void> stopOrderAlarmFor(String? orderId) async {
  if (orderId != null && orderId.isNotEmpty) ringingOrders.remove(orderId);
  if (ringingOrders.isEmpty) _el?.pause();
}

Future<void> requestFullScreenPerm() async {}
