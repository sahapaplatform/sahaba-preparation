import 'dart:async';
import 'dart:typed_data';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';

// ===================== push =====================

final flutterLocalNotifications = FlutterLocalNotificationsPlugin();
final navKey = GlobalKey<NavigatorState>();
final orderEvents = StreamController<void>.broadcast();

// Orders the alarm is currently ringing for (foreground isolate). The alarm
// for order A must never be silenced by opening order B.
final ringingOrders = <String>{};

// Stable per-order notification id (Dart's String.hashCode changes between
// runs, so it can't key a notification).
int notifIdFor(String? orderId) {
  if (orderId == null || orderId.isEmpty) return 424242;
  var h = 0x811c9dc5;
  for (final c in orderId.codeUnits) {
    h ^= c;
    h = (h * 0x01000193) & 0x7fffffff;
  }
  return h;
}

const ordersChannel = AndroidNotificationChannel(
  'orders_alarm',
  'طلبات جديدة',
  description: 'إشعار بصوت عالي عند وصول طلب جديد',
  importance: Importance.max,
  playSound: true,
  sound: RawResourceAndroidNotificationSound('order_alarm'),
  enableVibration: true,
  audioAttributesUsage: AudioAttributesUsage.alarm,
  showBadge: true,
);

// The alarm keeps ringing until the order is opened: Android plays a channel
// sound once, so we replay the notification every few seconds.
Timer? alarmTimer;

NotificationDetails orderAlarmDetails() => NotificationDetails(
      android: AndroidNotificationDetails(
        ordersChannel.id,
        ordersChannel.name,
        channelDescription: ordersChannel.description,
        importance: Importance.max,
        priority: Priority.max,
        playSound: true,
        sound: const RawResourceAndroidNotificationSound('order_alarm'),
        fullScreenIntent: true,
        category: AndroidNotificationCategory.alarm,
        visibility: NotificationVisibility.public,
        audioAttributesUsage: AudioAttributesUsage.alarm,
        ticker: 'طلب جديد',
        // FLAG_INSISTENT: the alarm sound loops until the notification is
        // opened or cancelled. This is what rings when the app is killed.
        additionalFlags: Int32List.fromList([4]),
      ),
    );

// ~60 seconds of replay on top of FLAG_INSISTENT (some OEMs ignore the
// flag): a busy kitchen can miss the first rounds.
Future<void> ringOrderAlarm(String title, String body,
    {int id = 424242, int repeats = 15, String payload = ''}) async {
  alarmTimer?.cancel();
  await flutterLocalNotifications.show(id, title, body, orderAlarmDetails(),
      payload: payload);
  var left = repeats;
  alarmTimer = Timer.periodic(const Duration(seconds: 4), (t) async {
    if (left-- <= 0) {
      t.cancel();
      return;
    }
    await flutterLocalNotifications.show(id, title, body, orderAlarmDetails(),
        payload: payload);
  });
}

Future<void> stopOrderAlarm() async {
  alarmTimer?.cancel();
  alarmTimer = null;
  ringingOrders.clear();
  await flutterLocalNotifications.cancelAll();
}

// Stops the alarm for ONE order only; other new orders keep ringing.
Future<void> stopOrderAlarmFor(String? orderId) async {
  if (orderId != null && orderId.isNotEmpty) ringingOrders.remove(orderId);
  await flutterLocalNotifications.cancel(notifIdFor(orderId));
  if (ringingOrders.isEmpty) {
    alarmTimer?.cancel();
    alarmTimer = null;
  }
}

// Runs in a separate isolate when the app is backgrounded or killed (the
// backend sends data-only messages so this always fires). Posts the loud
// insistent alarm notification directly.
@pragma('vm:entry-point')
Future<void> fcmBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  final d = message.data;
  final oid = d['order_id'] as String?;
  final plugin = FlutterLocalNotificationsPlugin();
  await plugin.initialize(const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher')));
  await plugin.show(
    notifIdFor(oid),
    d['title'] ?? 'طلب جديد',
    d['body'] ?? 'وصلك طلب جديد',
    orderAlarmDetails(),
    payload: oid ?? '',
  );
}

Future<void> setupPush() async {
  await Firebase.initializeApp();
  FirebaseMessaging.onBackgroundMessage(fcmBackgroundHandler);
  const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
  await flutterLocalNotifications.initialize(
    const InitializationSettings(android: androidInit),
    onDidReceiveNotificationResponse: (res) {
      // Tapping an alarm notification stops that order's alarm only.
      if (res.id != null) flutterLocalNotifications.cancel(res.id!);
      final p = res.payload;
      if (p != null && p.isNotEmpty) ringingOrders.remove(p);
      if (ringingOrders.isEmpty) {
        alarmTimer?.cancel();
        alarmTimer = null;
      }
      orderEvents.add(null);
    },
  );
  final android = flutterLocalNotifications
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
  // Android remembers a channel's sound, so an updated alarm file only takes
  // effect when the channel is recreated.
  await android?.deleteNotificationChannel(ordersChannel.id);
  await android?.createNotificationChannel(ordersChannel);
  final fm = FirebaseMessaging.instance;
  // Permission is NOT requested here: the restaurant is asked only when it
  // taps the notification step in the setup guide or in Settings.
  final settings = await fm.getNotificationSettings();
  if (settings.authorizationStatus == AuthorizationStatus.denied) {
    await setPushStatus('إذن الإشعارات مش متفعل على النظام');
  }
  FirebaseMessaging.onMessage.listen((m) async {
    orderEvents.add(null);
    // Messages are data-only (so the killed-app handler also fires); the
    // title/body arrive in data.
    final d = m.data;
    final oid = d['order_id'] as String?;
    if (oid != null && oid.isNotEmpty) ringingOrders.add(oid);
    await ringOrderAlarm(d['title'] ?? 'طلب جديد', d['body'] ?? 'وصلك طلب جديد',
        id: notifIdFor(oid), payload: oid ?? '');
  });
  FirebaseMessaging.onMessageOpenedApp.listen((m) => orderEvents.add(null));
}

Future<void> setPushStatus(String s) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('push_status', s);
  } catch (_) {}
}

// One readable Arabic line for the Settings tile: connected or not, no raw
// key/value dumps. Details live in fcmDiagRows behind a tap.
String fcmConfigLine() {
  try {
    Firebase.app();
    return 'الإشعارات متصلة وشغالة';
  } catch (e) {
    return 'خدمة الإشعارات مش متظبطة';
  }
}

// Label/value pairs shown in the diagnostics dialog: enough to confirm the app
// runs against the right Firebase project, in Arabic with readable labels.
List<List<String>> fcmDiagRows() {
  try {
    final o = Firebase.app().options;
    final k = o.apiKey;
    final tail = k.length > 6 ? k.substring(k.length - 6) : k;
    return [
      ['الحالة', 'متصل بخدمة الإشعارات'],
      ['المشروع', o.projectId],
      ['التطبيق', o.appId.split(':').last],
      ['المفتاح', '\u200E...$tail'],
    ];
  } catch (e) {
    return [
      ['الحالة', 'خدمة الإشعارات مش متظبطة'],
    ];
  }
}

// Settings shows this line, so it is always a plain Arabic sentence.
String fcmErrorText(Object e) => 'تعذر الاتصال بخدمة الإشعارات، هنحاول تاني';

bool _tokenRefreshHooked = false;

// getToken retries with backoff: one Firebase hiccup or a flaky kitchen
// connection must not leave the phone unregistered until someone taps again.
Future<void> registerPushToken({bool manual = false}) async {
  final waits = manual
      ? const [Duration.zero, Duration(seconds: 3)]
      : const [
          Duration.zero,
          Duration(seconds: 3),
          Duration(seconds: 10),
          Duration(seconds: 30)
        ];
  Object? last;
  for (var i = 0; i < waits.length; i++) {
    if (waits[i] != Duration.zero) {
      await Future<void>.delayed(waits[i]);
    }
    try {
      final t = await FirebaseMessaging.instance.getToken();
      if (t == null) {
        last = 'null';
        await setPushStatus(
            'محاولة ${i + 1}/${waits.length}: لسه مفيش تسجيل للإشعارات');
        continue;
      }
      await Api.call('POST', 'app/push-token',
          body: {'fcm_token': t, 'platform': 'android'});
      await setPushStatus(
          'تمام: التوكن اتسجل ${DateTime.now().toString().substring(0, 16)}');
      if (!_tokenRefreshHooked) {
        _tokenRefreshHooked = true;
        FirebaseMessaging.instance.onTokenRefresh.listen((t) {
          Api.call('POST', 'app/push-token',
              body: {'fcm_token': t, 'platform': 'android'});
        });
      }
      return;
    } catch (e) {
      last = e;
      await setPushStatus(
          'محاولة ${i + 1}/${waits.length} فشلت: ${fcmErrorText(e)}');
    }
  }
  await setPushStatus('فشل التسجيل: ${fcmErrorText(last ?? '')}');
}


// Notification permission check + request (settings alarm test).
Future<bool> notifPermGranted() async {
  final android = flutterLocalNotifications
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
  var enabled = await android?.areNotificationsEnabled() ?? true;
  if (!enabled) {
    await android?.requestNotificationsPermission();
    enabled = await android?.areNotificationsEnabled() ?? true;
  }
  return enabled;
}

// Settings tile: request the notification permission outright.
Future<void> requestNotifPerm() async {
  await flutterLocalNotifications
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
      ?.requestNotificationsPermission();
  try {
    await FirebaseMessaging.instance
        .requestPermission(alert: true, badge: true, sound: true);
  } catch (_) {}
}

// Android 14+: showing the order alarm over the lock screen needs its own
// switch. Asked only when the restaurant taps the tile.
Future<void> requestFullScreenPerm() async {
  try {
    await flutterLocalNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestFullScreenIntentPermission();
  } catch (_) {}
}

// Deletes this device's push token before logout (settings screen).
Future<void> unregisterPushToken() async {
  try {
    final t = await FirebaseMessaging.instance.getToken();
    if (t != null) {
      await Api.call('DELETE', 'app/push-token', body: {'fcm_token': t});
    }
  } catch (_) {}
}
