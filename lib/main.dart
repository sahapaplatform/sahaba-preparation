import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:android_intent_plus/android_intent.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart' as intl;
import 'package:shared_preferences/shared_preferences.dart';

// ===================== i18n =====================

// Root language state: switching language rebuilds the app in place.
// (Pushing a new MaterialApp over the old one crashed: two apps shared one
// navigator key.)
final langNotifier = ValueNotifier<String>('ar');

class T {
  static String lang = 'ar';
  static const _m = {
    'ar': {
      'app_name': 'منيو — طلبات المطعم',
      'activate_title': 'تفعيل التطبيق',
      'activate_hint': 'اكتب كود المطعم',
      'activate_btn': 'تفعيل',
      'activate_bad': 'الكود غلط، تأكد وحاول تاني',
      'orders': 'الطلبات',
      'items': 'الأصناف',
      'hours': 'المواعيد',
      'settings': 'الإعدادات',
      'tab_new': 'جديد',
      'tab_active': 'قيد التنفيذ',
      'tab_last': 'جاهز/في الطريق',
      'tab_done': 'منتهي',
      'no_orders': 'مفيش طلبات هنا',
      'confirm': 'تأكيد الطلب',
      'start_prep': 'بدء التحضير',
      'ready': 'الطلب جاهز',
      'out_delivery': 'خرج للتوصيل',
      'delivered': 'تم التسليم',
      'cancel': 'إلغاء الطلب',
      'cancel_reason': 'سبب الإلغاء',
      'cash_collect': 'تم تحصيل الكاش',
      'cash_due': 'كاش مستحق',
      'paid': 'مدفوع',
      'pending': 'بانتظار الدفع',
      'pickup': 'استلام',
      'delivery': 'توصيل',
      'order': 'طلب',
      'customer': 'العميل',
      'address': 'العنوان',
      'notes': 'ملاحظات',
      'total': 'الإجمالي',
      'subtotal': 'الأصناف',
      'delivery_fee': 'التوصيل',
      'service_fee': 'رسوم الخدمة',
      'discount': 'الخصم',
      'qty': 'الكمية',
      'save': 'حفظ',
      'saved': 'اتحفظ',
      'closed_day': 'مغلق',
      'from': 'من',
      'to': 'إلى',
      'subscription': 'الاشتراك',
      'plan': 'الباقة',
      'status': 'الحالة',
      'sub_start': 'بداية الاشتراك',
      'sub_end': 'تاريخ الانتهاء',
      'sub_duration': 'مدة الاشتراك',
      'days_left': 'الأيام المتبقية',
      'day_unit': 'يوم',
      'active': 'ساري',
      'expired': 'منتهي',
      'cancelled': 'ملغي',
      'no_sub': 'مفيش اشتراك مسجل',
      'notif_perm': 'تفعيل الإشعارات',
      'notif_perm_sub': 'اسمح بالإشعارات عشان توصلك الطلبات بصوت',
      'battery': 'استثناء توفير البطارية',
      'battery_sub': 'مهم عشان الإشعار يوصل والتطبيق مقفول',
      'language': 'English',
      'logout': 'تسجيل الخروج',
      'retry': 'حاول تاني',
      'error': 'حصل خطأ في الاتصال',
      'items_empty': 'مفيش أصناف',
      'available': 'متاح',
      'st_new': 'جديد',
      'st_confirmed': 'مؤكد',
      'st_preparing': 'قيد التحضير',
      'st_ready': 'جاهز',
      'st_out_for_delivery': 'خرج للتوصيل',
      'st_delivered': 'تم التسليم',
      'st_cancelled': 'ملغي',
      'payment': 'الدفع',
      'method_cash': 'كاش عند الاستلام',
      'method_card': 'كارت',
      'method_wallet': 'محفظة',
      'time': 'الوقت',
      'session_expired': 'انتهت الجلسة، فعّل التطبيق من جديد',
      'back': 'رجوع',
      'confirm_cancel': 'تأكيد الإلغاء',
      'push_status_title': 'حالة تسجيل الإشعارات',
      'push_status_none': 'لسه ما اتسجلش',
      'push_diag_title': 'تشخيص الإشعارات',
      'notif_blocked': 'الإشعارات مقفولة للتطبيق من إعدادات الموبايل. فعّلها عشان الإنذار يشتغل.',
      'open_settings': 'افتح إعدادات الإشعارات',
      'alarm_test': 'تجربة صوت الإنذار',
      'alarm_test_sub': 'بيشغل الإنذار محليًا من غير ما يوصل طلب',
      'alarm_test_title': 'طلب جديد #تجربة',
      'alarm_test_body': 'الإنذار بيفضل يرن لحد ما تفتح الطلب',
      'setup_alerts_title': 'تنبيهات الطلبات',
      'setup_alerts_body': 'عشان الإنذار يرن بصوت عالي حتى والتطبيق مقفول: فعّل الإشعارات واستثنِ التطبيق من توفير البطارية. الخطوتين موجودين في الإعدادات.',
      'setup_now': 'افتح الإعدادات',
      'later': 'لاحقًا',
    },
    'en': {
      'app_name': 'Menue — Restaurant Orders',
      'activate_title': 'Activate app',
      'activate_hint': 'Enter restaurant code',
      'activate_btn': 'Activate',
      'activate_bad': 'Wrong code, check and try again',
      'orders': 'Orders',
      'items': 'Items',
      'hours': 'Hours',
      'settings': 'Settings',
      'tab_new': 'New',
      'tab_active': 'In progress',
      'tab_last': 'Ready/Out',
      'tab_done': 'Finished',
      'no_orders': 'No orders here',
      'confirm': 'Confirm order',
      'start_prep': 'Start preparing',
      'ready': 'Order ready',
      'out_delivery': 'Out for delivery',
      'delivered': 'Delivered',
      'cancel': 'Cancel order',
      'cancel_reason': 'Cancellation reason',
      'cash_collect': 'Cash collected',
      'cash_due': 'Cash due',
      'paid': 'Paid',
      'pending': 'Pending payment',
      'pickup': 'Pickup',
      'delivery': 'Delivery',
      'order': 'Order',
      'customer': 'Customer',
      'address': 'Address',
      'notes': 'Notes',
      'total': 'Total',
      'subtotal': 'Items',
      'delivery_fee': 'Delivery',
      'service_fee': 'Service fee',
      'discount': 'Discount',
      'qty': 'Qty',
      'save': 'Save',
      'saved': 'Saved',
      'closed_day': 'Closed',
      'from': 'From',
      'to': 'To',
      'subscription': 'Subscription',
      'plan': 'Plan',
      'status': 'Status',
      'sub_start': 'Started',
      'sub_end': 'Ends at',
      'sub_duration': 'Duration',
      'days_left': 'Days left',
      'day_unit': 'days',
      'active': 'Active',
      'expired': 'Expired',
      'cancelled': 'Cancelled',
      'no_sub': 'No subscription on record',
      'notif_perm': 'Enable notifications',
      'notif_perm_sub': 'Allow notifications so orders arrive with sound',
      'battery': 'Battery optimization exemption',
      'battery_sub': 'Needed so alerts arrive while the app is closed',
      'language': 'العربية',
      'logout': 'Log out',
      'retry': 'Retry',
      'error': 'Connection error',
      'items_empty': 'No items',
      'available': 'Available',
      'st_new': 'New',
      'st_confirmed': 'Confirmed',
      'st_preparing': 'Preparing',
      'st_ready': 'Ready',
      'st_out_for_delivery': 'Out for delivery',
      'st_delivered': 'Delivered',
      'st_cancelled': 'Cancelled',
      'payment': 'Payment',
      'method_cash': 'Cash on delivery',
      'method_card': 'Card',
      'method_wallet': 'Wallet',
      'time': 'Time',
      'session_expired': 'Session expired, activate the app again',
      'back': 'Back',
      'confirm_cancel': 'Confirm cancellation',
      'push_status_title': 'Push registration status',
      'push_status_none': 'Not registered yet',
      'push_diag_title': 'Push diagnostics',
      'notif_blocked': 'Notifications are blocked for this app in the phone settings. Enable them so the alarm works.',
      'open_settings': 'Open notification settings',
      'alarm_test': 'Test alarm sound',
      'alarm_test_sub': 'Plays the alarm locally without an order',
      'alarm_test_title': 'Test order #demo',
      'alarm_test_body': 'The alarm keeps ringing until the order is opened',
      'setup_alerts_title': 'Order alerts',
      'setup_alerts_body': 'To make the alarm ring loudly even with the app closed: allow notifications and exempt the app from battery optimization. Both switches are in Settings.',
      'setup_now': 'Open settings',
      'later': 'Later',
    },
  };
  static String s(String k) => _m[lang]?[k] ?? k;
}

// ===================== API =====================

class Api {
  static const base =
      'https://tarcvpgbkznnpsnyxuth.supabase.co/functions/v1/api';
  static String? token;
  // One shared client: connections stay open (keep-alive), so requests after
  // the first skip the TCP+TLS handshake.
  static final http.Client _c = http.Client();

  static Future<bool>? _refreshFuture;

  // The app token lives 30 days; when it nears expiry the first 401 swaps it
  // for a fresh one and the request retries transparently.
  static Future<bool> _refresh() =>
      _refreshFuture ??= _doRefresh().whenComplete(() => _refreshFuture = null);

  static Future<bool> _doRefresh() async {
    final t = token;
    if (t == null) return false;
    try {
      final r = await _c
          .post(Uri.parse('$base/app/refresh'),
              headers: {'authorization': 'Bearer $t'})
          .timeout(const Duration(seconds: 20));
      if (r.statusCode != 200) return false;
      final j = jsonDecode(r.body);
      if (j is! Map || j['token'] is! String) return false;
      token = j['token'] as String;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('token', token!);
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<void> forceLogout() async {
    token = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    final nav = navKey.currentState;
    if (nav != null) {
      nav.pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const ActivateScreen()),
          (_) => false);
      final ctx = navKey.currentContext;
      if (ctx != null) {
        ScaffoldMessenger.of(ctx)
            .showSnackBar(SnackBar(content: Text(T.s('session_expired'))));
      }
    }
  }

  static Future<dynamic> call(String method, String path,
      {Object? body, bool auth = true, bool retried401 = false}) async {
    final uri = Uri.parse('$base/$path');
    final b = body == null ? null : jsonEncode(body);
    Future<http.Response> send() {
      final headers = <String, String>{'content-type': 'application/json'};
      if (auth && token != null) headers['authorization'] = 'Bearer $token';

      switch (method) {
        case 'GET':
          return _c.get(uri, headers: headers);
        case 'POST':
          return _c.post(uri, headers: headers, body: b);
        case 'PUT':
          return _c.put(uri, headers: headers, body: b);
        case 'PATCH':
          return _c.patch(uri, headers: headers, body: b);
        case 'DELETE':
          return _c.delete(uri, headers: headers, body: b);
        default:
          throw Exception('bad method');
      }
    }

    http.Response r;
    try {
      r = await send().timeout(const Duration(seconds: 20));
    } catch (_) {
      if (method != 'GET') rethrow;
      // One retry for reads: a dropped keep-alive connection must not fail
      // the screen.
      r = await send().timeout(const Duration(seconds: 20));
    }
    if (r.statusCode == 401 && auth && token != null && !retried401) {
      if (await _refresh()) {
        return call(method, path, body: body, auth: auth, retried401: true);
      }
      await forceLogout();
      throw ApiError('UNAUTHENTICATED');
    }
    final j = r.body.isEmpty ? {} : jsonDecode(r.body);
    if (r.statusCode >= 400) {
      throw ApiError(j is Map ? (j['error'] ?? 'ERROR') : 'ERROR');
    }
    return j;
  }
}

class ApiError implements Exception {
  final String code;
  ApiError(this.code);
  @override
  String toString() => code;
}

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
  final perm = await fm.requestPermission(alert: true, badge: true, sound: true);
  if (perm.authorizationStatus != AuthorizationStatus.authorized) {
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

// What the app is actually running with: if the embedded Firebase config is
// wrong, this line says so without needing a debugger.
String fcmConfigLine() {
  try {
    final o = Firebase.app().options;
    final k = o.apiKey;
    final tail = k.length > 6 ? k.substring(k.length - 6) : k;
    final app = o.appId.split(':').last;
    return 'project=${o.projectId} app=$app key=...$tail';
  } catch (e) {
    return 'Firebase مش متظبط: $e';
  }
}

String fcmErrorText(Object e) {
  final s = e.toString().replaceAll('\n', ' ');
  return s.length > 300 ? '${s.substring(0, 300)}…' : s;
}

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
        last = 'getToken رجع null';
        await setPushStatus(
            'محاولة ${i + 1}/${waits.length}: مفيش FCM token (null)');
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
  await setPushStatus('فشل التسجيل: ${fcmErrorText(last ?? 'خطأ غير معروف')}');
}

// ===================== app =====================

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  T.lang = prefs.getString('lang') ?? 'ar';
  langNotifier.value = T.lang;
  Api.token = prefs.getString('token');
  String? rname = prefs.getString('restaurant_name');
  // Last known orders paint instantly; the network refresh follows behind.
  List<dynamic>? cachedOrders;
  final raw = prefs.getString('orders_cache');
  if (raw != null) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) cachedOrders = decoded;
    } catch (_) {}
  }
  // First frame must not wait on Firebase/network: push setup runs behind.
  runApp(MenueApp(
      activated: Api.token != null,
      restaurantName: rname,
      cachedOrders: cachedOrders));
  unawaited(() async {
    try {
      await setupPush();
    } catch (_) {}
    if (Api.token != null) {
      // re-register on every start so a failed first attempt heals itself
      try {
        await registerPushToken();
      } catch (_) {}
    }
  }());
}

class MenueApp extends StatelessWidget {
  final bool activated;
  final String? restaurantName;
  final List<dynamic>? cachedOrders;
  const MenueApp(
      {super.key,
      required this.activated,
      this.restaurantName,
      this.cachedOrders});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: langNotifier,
      builder: (_, __, ___) => MaterialApp(
        navigatorKey: navKey,
      debugShowCheckedModeBanner: false,
      title: T.s('app_name'),
      locale: Locale(T.lang),
      builder: (ctx, child) => Directionality(
        textDirection: T.lang == 'ar' ? TextDirection.rtl : TextDirection.ltr,
        child: child!,
      ),
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF0E7A3D),
        fontFamily: 'sans',
      ),
        home: activated
            ? HomeScreen(
                restaurantName: restaurantName ?? '',
                cachedOrders: cachedOrders)
            : const ActivateScreen(),
      ),
    );
  }
}

// ===================== activation =====================

class ActivateScreen extends StatefulWidget {
  const ActivateScreen({super.key});
  @override
  State<ActivateScreen> createState() => _ActivateScreenState();
}

class _ActivateScreenState extends State<ActivateScreen> {
  final ctrl = TextEditingController();
  bool busy = false;
  String? error;

  Future<void> doActivate() async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final j = await Api.call('POST', 'app/activate',
          body: {'code': ctrl.text.trim()}, auth: false);
      Api.token = j['token'];
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('token', j['token']);
      await prefs.setString(
          'restaurant_name', j['restaurant']?['name'] ?? '');
      await prefs.setString(
          'restaurant_slug', j['restaurant']?['slug'] ?? '');
      unawaited(registerPushToken());
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(
          builder: (_) =>
              HomeScreen(restaurantName: j['restaurant']?['name'] ?? '')));
    } on ApiError catch (e) {
      setState(() =>
          error = e.code == 'INVALID_CODE' ? T.s('activate_bad') : T.s('error'));
    } catch (_) {
      setState(() => error = T.s('error'));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.restaurant, size: 64, color: Color(0xFF0E7A3D)),
              const SizedBox(height: 16),
              Text(T.s('activate_title'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 24, fontWeight: FontWeight.bold)),
              const SizedBox(height: 24),
              TextField(
                controller: ctrl,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 20, letterSpacing: 2),
                decoration: InputDecoration(
                  hintText: T.s('activate_hint'),
                  border: const OutlineInputBorder(),
                  errorText: error,
                ),
                onSubmitted: (_) => doActivate(),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: busy ? null : doActivate,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: busy
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : Text(T.s('activate_btn'),
                          style: const TextStyle(fontSize: 18)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ===================== home =====================

class HomeScreen extends StatefulWidget {
  final String restaurantName;
  final List<dynamic>? cachedOrders;
  const HomeScreen(
      {super.key, required this.restaurantName, this.cachedOrders});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int tab = 0;
  late final List<Widget> pages;

  @override
  void initState() {
    super.initState();
    pages = [
      OrdersScreen(cachedOrders: widget.cachedOrders),
      const ItemsScreen(),
      const HoursScreen(),
      SettingsScreen(restaurantName: widget.restaurantName),
    ];
    // One-time per install: point the kitchen at the two system switches the
    // alarm depends on (notification permission, battery exemption).
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool('alerts_setup_prompted') == true || !mounted) return;
      await prefs.setBool('alerts_setup_prompted', true);
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(T.s('setup_alerts_title')),
          content: Text(T.s('setup_alerts_body')),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(T.s('later'))),
            FilledButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  setState(() => tab = 3);
                },
                child: Text(T.s('setup_now'))),
          ],
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // IndexedStack keeps every tab alive: no refetch or lost scroll on
      // tab switches.
      body: IndexedStack(index: tab, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: [
          NavigationDestination(
              icon: const Icon(Icons.receipt_long), label: T.s('orders')),
          NavigationDestination(
              icon: const Icon(Icons.fastfood), label: T.s('items')),
          NavigationDestination(
              icon: const Icon(Icons.schedule), label: T.s('hours')),
          NavigationDestination(
              icon: const Icon(Icons.settings), label: T.s('settings')),
        ],
      ),
    );
  }
}

// ===================== orders =====================

const statusKeys = [
  'new',
  'confirmed',
  'preparing',
  'ready',
  'out_for_delivery',
  'delivered',
  'cancelled'
];

String stLabel(String s) => T.s('st_$s');

class OrdersScreen extends StatefulWidget {
  final List<dynamic>? cachedOrders;
  const OrdersScreen({super.key, this.cachedOrders});
  @override
  State<OrdersScreen> createState() => OrdersScreenState();
}

class OrdersScreenState extends State<OrdersScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late TabController tabs;
  late List<dynamic> orders;
  late bool loading;
  bool failed = false;
  Timer? poll;
  StreamSubscription? sub;

  static const groups = [
    ['new'],
    ['confirmed', 'preparing'],
    ['ready', 'out_for_delivery'],
    ['delivered', 'cancelled'],
  ];

  @override
  void initState() {
    super.initState();
    tabs = TabController(length: 4, vsync: this);
    // Cached orders paint in the first frame; the refresh replaces them.
    orders = widget.cachedOrders ?? [];
    loading = widget.cachedOrders == null;
    WidgetsBinding.instance.addObserver(this);
    load(quiet: widget.cachedOrders != null);
    poll = Timer.periodic(const Duration(seconds: 20), (_) => load(quiet: true));
    sub = orderEvents.stream.listen((_) => load(quiet: true));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    poll?.cancel();
    sub?.cancel();
    tabs.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Returning to the app (icon or tray) always refreshes, so an order that
    // arrived while backgrounded shows at once instead of waiting for a poll.
    if (state == AppLifecycleState.resumed) load(quiet: true);
  }

  Future<void> load({bool quiet = false}) async {
    if (!quiet) setState(() {
      loading = true;
      failed = false;
    });
    try {
      final j = await Api.call('GET', 'app/orders?limit=200');
      if (!mounted) return;
      setState(() {
        orders = j['orders'] ?? [];
        loading = false;
        failed = false;
      });
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('orders_cache', jsonEncode(orders));
      } catch (_) {}
    } catch (_) {
      if (!mounted) return;
      // A failed background refresh keeps showing the last good list; only
      // the first load or an explicit refresh may blank the screen.
      if (!quiet || orders.isEmpty) {
        setState(() {
          loading = false;
          failed = true;
        });
      }
    }
  }

  Future<void> act(String id, String action, {String? reason}) async {
    final i = orders.indexWhere((x) => x['id'] == id);
    Map<String, dynamic>? before;
    if (i >= 0) {
      before = Map<String, dynamic>.from(orders[i] as Map);
      setState(() {
        if (action == 'cash') {
          orders[i]['payment_status'] = 'paid';
        } else {
          orders[i]['status'] = action;
        }
      });
    }
    try {
      if (action == 'cash') {
        await Api.call('PATCH', 'app/orders/$id/cash-collected');
      } else {
        await Api.call('PATCH', 'app/orders/$id/status',
            body: {'status': action, if (reason != null) 'reason': reason});
      }
      unawaited(load(quiet: true));
    } catch (_) {
      if (i >= 0 && mounted) setState(() => orders[i] = before);
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(T.s('orders')),
        bottom: TabBar(
          controller: tabs,
          tabs: [
            Tab(text: T.s('tab_new')),
            Tab(text: T.s('tab_active')),
            Tab(text: T.s('tab_last')),
            Tab(text: T.s('tab_done')),
          ],
        ),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : failed
              ? Center(
                  child: TextButton(
                      onPressed: load, child: Text(T.s('retry'))))
              : TabBarView(
                  controller: tabs,
                  children: [
                    for (final g in groups)
                      RefreshIndicator(
                        onRefresh: load,
                        child: Builder(builder: (ctx) {
                          final list = orders
                              .where((o) => g.contains(o['status']))
                              .toList();
                          if (list.isEmpty) {
                            return ListView(children: [
                              const SizedBox(height: 120),
                              Center(child: Text(T.s('no_orders')))
                            ]);
                          }
                          return ListView.builder(
                            itemCount: list.length,
                            itemBuilder: (ctx, i) =>
                                OrderCard(o: list[i], onAct: act, onChanged: load),
                          );
                        }),
                      ),
                  ],
                ),
    );
  }
}

String money(dynamic v) {
  final d = (v is num) ? v.toDouble() : double.tryParse('$v') ?? 0;
  return d == d.roundToDouble()
      ? '${d.toStringAsFixed(0)} ج'
      : '${d.toStringAsFixed(2)} ج';
}

String fmtTime(String? iso) {
  if (iso == null) return '';
  final dt = DateTime.tryParse(iso)?.toLocal();
  if (dt == null) return '';
  return intl.DateFormat('yyyy-MM-dd HH:mm').format(dt);
}

class OrderCard extends StatelessWidget {
  final dynamic o;
  final Future<void> Function(String id, String action, {String? reason}) onAct;
  final Future<void> Function({bool quiet}) onChanged;
  const OrderCard(
      {super.key, required this.o, required this.onAct, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final isCash = o['payment_method'] == 'cash';
    final payLabel = isCash
        ? (o['payment_status'] == 'paid' ? T.s('paid') : T.s('cash_due'))
        : T.s('paid');
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: ListTile(
        onTap: () {
          // Opening the order means the kitchen saw it: stop THIS order's
          // alarm only - a newer order keeps ringing.
          if (o['status'] == 'new') stopOrderAlarmFor('${o['id']}');
          showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            builder: (_) => OrderSheet(o: o, onAct: onAct, onChanged: onChanged),
          );
        },
        title: Row(children: [
          Text('#${o['order_number']}',
              style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(width: 8),
          Chip(
            label: Text(stLabel(o['status']),
                style: const TextStyle(fontSize: 12)),
            visualDensity: VisualDensity.compact,
          ),
          const Spacer(),
          Text(money(o['total']),
              style: const TextStyle(fontWeight: FontWeight.bold)),
        ]),
        subtitle: Text(
            '${o['order_type'] == 'pickup' ? T.s('pickup') : T.s('delivery')} · $payLabel · ${o['customer_name']} · ${fmtTime(o['created_at'])}'),
      ),
    );
  }
}

class OrderSheet extends StatefulWidget {
  final dynamic o;
  final Future<void> Function(String id, String action, {String? reason}) onAct;
  final Future<void> Function({bool quiet}) onChanged;
  const OrderSheet(
      {super.key, required this.o, required this.onAct, required this.onChanged});
  @override
  State<OrderSheet> createState() => _OrderSheetState();
}

class _OrderSheetState extends State<OrderSheet> {
  Future<void> doAct(String action, {String? reason}) async {
    // The list updates optimistically, so the sheet can close at once.
    Navigator.of(context).pop();
    try {
      await widget.onAct(widget.o['id'], action, reason: reason);
    } catch (_) {
      final ctx = navKey.currentContext;
      if (ctx != null) {
        ScaffoldMessenger.of(ctx)
            .showSnackBar(SnackBar(content: Text(T.s('error'))));
      }
    }
  }

  Future<void> cancelFlow() async {
    final c = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(T.s('cancel')),
        content: TextField(
            controller: c,
            decoration: InputDecoration(hintText: T.s('cancel_reason'))),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(T.s('back'))),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              child: Text(T.s('confirm_cancel'))),
        ],
      ),
    );
    if (ok == true) await doAct('cancelled', reason: c.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.o;
    final status = o['status'];
    final method = '${o['payment_method']}';
    final methodLabel = method == 'cash'
        ? T.s('method_cash')
        : method == 'wallet'
            ? T.s('method_wallet')
            : T.s('method_card');
    final isPaid = o['payment_status'] == 'paid';
    final items = (o['items'] as List?) ?? [];
    final actions = <Widget>[];
    if (!['delivered', 'cancelled'].contains(status)) {
      if (status == 'new') {
        actions.add(FilledButton(
            onPressed: () => doAct('confirmed'),
            child: Text(T.s('confirm'))));
      }
      if (status == 'confirmed') {
        actions.add(FilledButton(
            onPressed: () => doAct('preparing'),
            child: Text(T.s('start_prep'))));
      }
      if (status == 'preparing') {
        actions.add(FilledButton(
            onPressed: () => doAct('ready'), child: Text(T.s('ready'))));
      }
      if (status == 'ready') {
        actions.add(FilledButton(
            onPressed: () => doAct(
                o['order_type'] == 'delivery' ? 'out_for_delivery' : 'delivered'),
            child: Text(o['order_type'] == 'delivery'
                ? T.s('out_delivery')
                : T.s('delivered'))));
      }
      if (status == 'out_for_delivery') {
        actions.add(FilledButton(
            onPressed: () => doAct('delivered'),
            child: Text(T.s('delivered'))));
      }
      if (method == 'cash' && !isPaid) {
        actions.add(FilledButton.tonal(
            onPressed: () => doAct('cash'),
            child: Text(T.s('cash_collect'))));
      }
      actions.add(TextButton(
          onPressed: cancelFlow,
          child:
              Text(T.s('cancel'), style: const TextStyle(color: Colors.red))));
    }

    final addressParts = [
      o['delivery_zone_name_snapshot'],
      o['delivery_address'],
      o['address_landmark'],
      o['building_number'],
      o['floor_number'],
      o['apartment_number']
    ].where((x) => x != null && '$x'.isNotEmpty).map((x) => '$x').join('، ');
    final customerNotes = '${o['customer_notes'] ?? ''}';

    Widget sec(String t) => Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 6),
        child: Text(t,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0E7A3D))));
    Widget row2(String l, String v, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(children: [
          Text(l,
              style: TextStyle(
                  fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
          const Spacer(),
          Text(v,
              style: TextStyle(
                  fontWeight: bold ? FontWeight.bold : FontWeight.normal,
                  fontSize: bold ? 16 : 14))
        ]));

    return Directionality(
      textDirection: T.lang == 'ar' ? TextDirection.rtl : TextDirection.ltr,
      child: Padding(
        padding:
            EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Text('${T.s('order')} #${o['order_number']}',
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.bold)),
              const Spacer(),
              Chip(label: Text(stLabel(status))),
            ]),
            const SizedBox(height: 2),
            Row(children: [
              Text(
                  o['order_type'] == 'pickup'
                      ? T.s('pickup')
                      : T.s('delivery'),
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(width: 10),
              const Icon(Icons.access_time, size: 14, color: Colors.black45),
              const SizedBox(width: 4),
              Text(fmtTime(o['created_at']),
                  style: const TextStyle(color: Colors.black54)),
            ]),
            sec(T.s('customer')),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        const Icon(Icons.person,
                            size: 16, color: Colors.black45),
                        const SizedBox(width: 6),
                        Expanded(
                            child: Text('${o['customer_name']}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold))),
                      ]),
                      const SizedBox(height: 4),
                      Row(children: [
                        const Icon(Icons.phone,
                            size: 16, color: Colors.black45),
                        const SizedBox(width: 6),
                        Text('${o['customer_phone']}',
                            textDirection: TextDirection.ltr),
                      ]),
                      if (o['order_type'] == 'delivery' &&
                          addressParts.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.location_on,
                                  size: 16, color: Colors.black45),
                              const SizedBox(width: 6),
                              Expanded(child: Text(addressParts)),
                            ]),
                      ],
                    ]),
              ),
            ),
            if (customerNotes.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.amber.shade200),
                ),
                child: Text('${T.s('notes')}: $customerNotes'),
              ),
            sec(T.s('items')),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(children: [
                  for (final it in items) ...[
                    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0x1A0E7A3D),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text('${it['quantity']}×',
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                          child: Text(
                              '${it['name']}${it['variant'] != null ? ' (${it['variant']})' : ''}')),
                      Text(money(it['total_price'])),
                    ]),
                    for (final m in (it['modifiers'] as List?) ?? [])
                      Padding(
                        padding:
                            const EdgeInsets.only(top: 2, right: 40, left: 40),
                        child: Row(children: [
                          Expanded(
                              child: Text('+ ${m['name']}',
                                  style: const TextStyle(
                                      fontSize: 12, color: Colors.black54))),
                          Text(money(m['total_price']),
                              style: const TextStyle(
                                  fontSize: 12, color: Colors.black54)),
                        ]),
                      ),
                    if ((it['notes'] ?? '').toString().isNotEmpty)
                      Padding(
                        padding:
                            const EdgeInsets.only(top: 2, right: 40, left: 40),
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: Text('${T.s('notes')}: ${it['notes']}',
                              style: const TextStyle(
                                  fontSize: 12, color: Colors.deepOrange)),
                        ),
                      ),
                    const SizedBox(height: 8),
                  ],
                ]),
              ),
            ),
            sec(T.s('payment')),
            Row(children: [
              Chip(
                  avatar: const Icon(Icons.payments, size: 16),
                  label: Text(methodLabel)),
              const SizedBox(width: 8),
              Chip(
                label: Text(isPaid
                    ? T.s('paid')
                    : (method == 'cash' ? T.s('cash_due') : T.s('pending'))),
                backgroundColor:
                    isPaid ? Colors.green.shade50 : Colors.orange.shade50,
              ),
            ]),
            const SizedBox(height: 8),
            row2(T.s('subtotal'), money(o['subtotal'])),
            if ((o['delivery_fee'] ?? 0) != 0)
              row2(T.s('delivery_fee'), money(o['delivery_fee'])),
            row2(T.s('service_fee'), money(o['service_fee'])),
            if ((o['coupon_discount'] ?? 0) != 0)
              row2(T.s('discount'), '-${money(o['coupon_discount'])}'),
            const Divider(height: 20),
            row2(T.s('total'), money(o['total']), bold: true),
            const SizedBox(height: 16),
            Wrap(spacing: 8, runSpacing: 8, children: actions),
          ]),
        ),
      ),
    );
  }
}

// ===================== items =====================

class ItemsScreen extends StatefulWidget {
  const ItemsScreen({super.key});
  @override
  State<ItemsScreen> createState() => _ItemsScreenState();
}

class _ItemsScreenState extends State<ItemsScreen> {
  List<dynamic> items = [];
  bool loading = true;
  bool failed = false;
  final toggling = <dynamic>{};

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final j = await Api.call('GET', 'app/items');
      if (mounted) {
        setState(() {
          items = j['items'] ?? [];
          loading = false;
          failed = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          loading = false;
          failed = true;
        });
      }
    }
  }

  Future<void> toggle(dynamic it, bool v) async {
    // One in-flight change per item: rapid flips must not race two PATCHes.
    if (toggling.contains(it['id'])) return;
    toggling.add(it['id']);
    setState(() => it['is_available'] = v);
    try {
      await Api.call('PATCH', 'app/items/${it['id']}',
          body: {'is_available': v});
    } catch (_) {
      if (mounted) {
        setState(() => it['is_available'] = !v);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(T.s('error'))));
      }
    } finally {
      toggling.remove(it['id']);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cats = <String, List<dynamic>>{};
    for (final it in items) {
      cats.putIfAbsent(it['category'] ?? '', () => []).add(it);
    }
    return Scaffold(
      appBar: AppBar(title: Text(T.s('items'))),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : failed
              ? Center(
                  child: TextButton(
                      onPressed: () {
                        setState(() {
                          loading = true;
                          failed = false;
                        });
                        load();
                      },
                      child: Text(T.s('retry'))))
              : items.isEmpty
              ? Center(child: Text(T.s('items_empty')))
              : RefreshIndicator(
                  onRefresh: load,
                  child: ListView(children: [
                    for (final e in cats.entries) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                        child: Text(e.key,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 16)),
                      ),
                      for (final it in e.value)
                        SwitchListTile(
                          title: Text(it['name']),
                          value: it['is_available'] == true,
                          onChanged: (v) => toggle(it, v),
                        ),
                    ],
                  ]),
                ),
    );
  }
}

// ===================== hours =====================

class HoursScreen extends StatefulWidget {
  const HoursScreen({super.key});
  @override
  State<HoursScreen> createState() => _HoursScreenState();
}

class _HoursScreenState extends State<HoursScreen> {
  static const daysAr = [
    'الأحد',
    'الاثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت'
  ];
  static const daysEn = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
  // Defaults mean the screen can never index an empty list after a failed
  // load (used to crash with RangeError offline).
  List<Map<String, dynamic>> hours = List.generate(
      7,
      (d) => {
            'day_of_week': d,
            'is_closed': false,
            'opens_at': '10:00',
            'closes_at': '23:59',
          });
  bool loading = true;
  bool failed = false;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final j = await Api.call('GET', 'app/hours');
      final got = {
        for (final h in (j['hours'] as List)) h['day_of_week'] as int: h
      };
      if (!mounted) return;
      setState(() {
        hours = List.generate(
            7,
            (d) => {
                  'day_of_week': d,
                  'is_closed': got[d]?['is_closed'] ?? false,
                  'opens_at': (got[d]?['opens_at'] ?? '10:00').toString(),
                  'closes_at': (got[d]?['closes_at'] ?? '23:59').toString(),
                });
        loading = false;
        failed = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          loading = false;
          failed = true;
        });
      }
    }
  }

  Future<void> save() async {
    setState(() => saving = true);
    try {
      await Api.call('PUT', 'app/hours', body: {'hours': hours});
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(T.s('saved'))));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(T.s('error'))));
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> pickTime(int day, bool open) async {
    final cur = (open ? hours[day]['opens_at'] : hours[day]['closes_at'])
        .toString()
        .split(':');
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
          hour: int.tryParse(cur[0]) ?? 10,
          minute: cur.length > 1 ? int.tryParse(cur[1]) ?? 0 : 0),
    );
    if (t == null) return;
    final v =
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
    setState(() {
      if (open) {
        hours[day]['opens_at'] = v;
      } else {
        hours[day]['closes_at'] = v;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final days = T.lang == 'ar' ? daysAr : daysEn;
    return Scaffold(
      appBar: AppBar(title: Text(T.s('hours'))),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : failed
              ? Center(
                  child: TextButton(
                      onPressed: () {
                        setState(() {
                          loading = true;
                          failed = false;
                        });
                        load();
                      },
                      child: Text(T.s('retry'))))
              : ListView(children: [
              for (var d = 0; d < 7; d++)
                ListTile(
                  title: Text(days[d]),
                  subtitle: hours[d]['is_closed'] == true
                      ? Text(T.s('closed_day'))
                      : Text(
                          '${hours[d]['opens_at']} - ${hours[d]['closes_at']}'),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    if (hours[d]['is_closed'] != true) ...[
                      IconButton(
                          icon: const Icon(Icons.login),
                          tooltip: T.s('from'),
                          onPressed: () => pickTime(d, true)),
                      IconButton(
                          icon: const Icon(Icons.logout),
                          tooltip: T.s('to'),
                          onPressed: () => pickTime(d, false)),
                    ],
                    Switch(
                        value: hours[d]['is_closed'] != true,
                        onChanged: (v) =>
                            setState(() => hours[d]['is_closed'] = !v)),
                  ]),
                ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: FilledButton(
                    onPressed: saving ? null : save,
                    child: Text(T.s('save'))),
              ),
            ]),
    );
  }
}

// ===================== settings / subscription =====================

class SettingsScreen extends StatefulWidget {
  final String restaurantName;
  const SettingsScreen({super.key, required this.restaurantName});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  Map<String, dynamic>? sub;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final j = await Api.call('GET', 'app/subscription');
      if (mounted) {
        setState(() {
          sub = j['subscription'] == null
              ? null
              : Map<String, dynamic>.from(j['subscription']);
          loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => loading = false);
    }
  }

  String subStatus(String? s) =>
      s == 'active' ? T.s('active') : s == 'expired' ? T.s('expired') : T.s('cancelled');

  @override
  Widget build(BuildContext context) {
    final df = intl.DateFormat('yyyy-MM-dd');
    return Scaffold(
      appBar: AppBar(title: Text(T.s('settings'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        ListTile(
          leading: const Icon(Icons.store),
          title: Text(widget.restaurantName),
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(T.s('subscription'),
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  if (loading)
                    const Center(child: CircularProgressIndicator())
                  else if (sub == null)
                    Text(T.s('no_sub'))
                  else ...[
                    Row(children: [
                      Text('${T.s('plan')}: ${sub!['plan_name']}'),
                      const Spacer(),
                      Chip(
                          label: Text(subStatus(sub!['status']),
                              style: const TextStyle(fontSize: 12)),
                          visualDensity: VisualDensity.compact),
                    ]),
                    Text(
                        '${T.s('sub_start')}: ${df.format(DateTime.parse(sub!['starts_at']).toLocal())}'),
                    Text(
                        '${T.s('sub_end')}: ${df.format(DateTime.parse(sub!['ends_at']).toLocal())}'),
                    Text(
                        '${T.s('sub_duration')}: ${sub!['duration_days']} ${T.s('day_unit')}'),
                    Text(
                        '${T.s('days_left')}: ${sub!['days_left']} ${T.s('day_unit')}',
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: (sub!['days_left'] as num) <= 7
                                ? Colors.red
                                : null)),
                  ],
                ]),
          ),
        ),
        const SizedBox(height: 8),
        ListTile(
          leading: const Icon(Icons.sync),
          title: Text(T.s('push_status_title')),
          subtitle: FutureBuilder<String?>(
            future: SharedPreferences.getInstance()
                .then((p) => p.getString('push_status') ?? T.s('push_status_none')),
            builder: (_, snap) => Text(snap.data ?? '...'),
          ),
          onTap: () async {
            // Re-register, then refresh this tile in place (pushReplacement
            // used to replace the whole HomeScreen and strand the user).
            await registerPushToken(manual: true);
            if (mounted) setState(() {});
          },
        ),
        ListTile(
          leading: const Icon(Icons.info_outline),
          title: Text(T.s('push_diag_title')),
          subtitle: Text(fcmConfigLine()),
        ),
        ListTile(
          leading: const Icon(Icons.volume_up),
          title: Text(T.s('alarm_test')),
          subtitle: Text(T.s('alarm_test_sub')),
          onTap: () async {
            // A blocked notification permission makes the local alarm silent;
            // say that plainly instead of letting it look like a broken alarm.
            final android = flutterLocalNotifications
                .resolvePlatformSpecificImplementation<
                    AndroidFlutterLocalNotificationsPlugin>();
            var enabled = await android?.areNotificationsEnabled() ?? true;
            if (!enabled) {
              await android?.requestNotificationsPermission();
              enabled = await android?.areNotificationsEnabled() ?? true;
            }
            if (!enabled) {
              if (!mounted) return;
              await showDialog<void>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: Text(T.s('notif_perm')),
                  content: Text(T.s('notif_blocked')),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        child: Text(T.s('back'))),
                    FilledButton(
                        onPressed: () async {
                          Navigator.of(ctx).pop();
                          await const AndroidIntent(
                            action:
                                'android.settings.APP_NOTIFICATION_SETTINGS',
                            arguments: {
                              'android.provider.extra.APP_PACKAGE':
                                  'app.menue.restaurant'
                            },
                          ).launch();
                        },
                        child: Text(T.s('open_settings'))),
                  ],
                ),
              );
              return;
            }
            await ringOrderAlarm(T.s('alarm_test_title'),
                T.s('alarm_test_body'),
                id: 999999, repeats: 15, payload: 'test');
          },
        ),
        ListTile(
          leading: const Icon(Icons.notifications_active),
          title: Text(T.s('notif_perm')),
          subtitle: Text(T.s('notif_perm_sub')),
          onTap: () async {
            await flutterLocalNotifications
                .resolvePlatformSpecificImplementation<
                    AndroidFlutterLocalNotificationsPlugin>()
                ?.requestNotificationsPermission();
          },
        ),
        ListTile(
          leading: const Icon(Icons.battery_saver),
          title: Text(T.s('battery')),
          subtitle: Text(T.s('battery_sub')),
          onTap: () async {
            const intent = AndroidIntent(
              action: 'android.settings.REQUEST_IGNORE_BATTERY_OPTIMIZATIONS',
              data: 'package:app.menue.restaurant',
            );
            await intent.launch();
          },
        ),
        ListTile(
          leading: const Icon(Icons.language),
          title: Text(T.s('language')),
          onTap: () async {
            T.lang = T.lang == 'ar' ? 'en' : 'ar';
            langNotifier.value = T.lang;
            final prefs = await SharedPreferences.getInstance();
            await prefs.setString('lang', T.lang);
          },
        ),
        ListTile(
          leading: const Icon(Icons.logout, color: Colors.red),
          title: Text(T.s('logout'), style: const TextStyle(color: Colors.red)),
          onTap: () async {
            try {
              final t = await FirebaseMessaging.instance.getToken();
              if (t != null) {
                await Api.call('DELETE', 'app/push-token',
                    body: {'fcm_token': t});
              }
            } catch (_) {}
            final prefs = await SharedPreferences.getInstance();
            await prefs.clear();
            Api.token = null;
            if (!mounted) return;
            Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const ActivateScreen()),
                (_) => false);
          },
        ),
      ]),
    );
  }
}
