import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:material_ui/material_ui.dart';

import './api_error.dart';
import '../constants/i18n.dart';
import '../../app/nav_key.dart';
import '../services/secure_store.dart';
import '../../features/activate/presentation/activate.dart';

export './api_error.dart';

// ===================== API =====================

class Api {
  // الافتراضي إنتاج، فالبناء اللايف مابيتغيّرش. قناة الـpreview بتتبني
  // بـ--dart-define=SUPABASE_URL=https://<staging>.supabase.co.
  static const project = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://tarcvpgbkznnpsnyxuth.supabase.co',
  );
  static const base = '$project/functions/v1/api';
  static String? token;
  // One shared client: connections stay open (keep-alive), so requests after
  // the first skip the TCP+TLS handshake.
  static final http.Client _c = http.Client();
  /// كل نداء بيتثبت على منطقة قاعدة البيانات (eu-west-1) بدل أقرب نقطة للمستخدم: الدالة تبقى جانب
  /// قاعدة البيانات فزمن الاستعلام يبقى واحد لكل المستخدمين. (query parameter عشان الـCORS.)
  static Uri _u(String path) => Uri.parse('$base/$path').replace(queryParameters: {
        ...Uri.splitQueryString(Uri.parse('$base/$path').query),
        'forceFunctionRegion': 'eu-west-1',
      });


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
          .post(_u('app/refresh'),
              headers: {'authorization': 'Bearer $t'})
          .timeout(const Duration(seconds: 20));
      if (r.statusCode != 200) return false;
      final j = jsonDecode(r.body);
      if (j is! Map || j['token'] is! String) return false;
      token = j['token'] as String;
      final prefs = await SharedPreferences.getInstance();
      // تفعيل جديد بيبدأ بجلسة realtime جديدة، مش بتوكن جهاز قديم على نفس المتصفح
      await SecureStore.deleteRtRefresh();
      // وكاش الطلبات واسم المتجر بتوع المتجر القديم ميفضلوش على نفس المتصفح
      await SecureStore.deleteCache();
      await prefs.remove('restaurant_name');
      await SecureStore.writeToken(token!);
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<void> forceLogout({bool notify = true}) async {
    token = null;
    final prefs = await SharedPreferences.getInstance();
    await SecureStore.deleteToken();
    // جلسة الـrealtime بتاعة الجهاز مالهاش لازمة بعد الخروج: لو متجر تانى اتفعّل على نفس
    // المتصفح مش هيقرا توكن refresh قديم ويجيب جلسة مربوطة بالجهاز القديم
    await SecureStore.deleteRtRefresh();
    // وكاش الطلبات بيترسم أول ما التطبيق يفتح، فلو فضل المتجر الجديد هيشوف طلبات المتجر القديم
    await SecureStore.deleteCache();
    await prefs.remove('restaurant_name');
    final nav = navKey.currentState;
    if (nav != null) {
      nav.pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const ActivateScreen()),
          (_) => false);
      final ctx = navKey.currentContext;
      // A logout the user asked for is not an expired session, so it says nothing.
      if (notify && ctx != null && ctx.mounted) {
        ScaffoldMessenger.of(ctx)
            .showSnackBar(SnackBar(content: Text(T.s('session_expired'))));
      }
    }
  }

  // Extends the device token every time the app opens, without touching the realtime session or the
  // offline cache: the app token lives 30 days (APP_TTL in the api function), so a restaurant that
  // opens the app at least once a month never has to type its code again. Silent on any failure.
  static Future<void> extendOnOpen() async {
    final t = token;
    if (t == null) return;
    try {
      final r = await _c
          .post(_u('app/refresh'), headers: {'authorization': 'Bearer $t'})
          .timeout(const Duration(seconds: 15));
      if (r.statusCode != 200) return;
      final j = jsonDecode(r.body);
      if (j is Map && j['token'] is String) {
        token = j['token'] as String;
        await SecureStore.writeToken(token!);
      }
    } catch (_) {}
  }

  static Future<dynamic> call(String method, String path,
      {Object? body, bool auth = true, bool retried401 = false}) async {
    final uri = _u(path);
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
    final dynamic j;
    try {
      j = r.body.isEmpty ? {} : jsonDecode(r.body);
    } catch (_) {
      // رد مش JSON (صفحة خطأ من الـgateway مثلًا): السيرفر رد، فده مش «مفيش نت».
      if (r.statusCode >= 400) throw ApiError('ERROR', status: r.statusCode);
      rethrow;
    }
    if (r.statusCode >= 400) {
      throw ApiError(j is Map ? (j['error'] ?? 'ERROR') : 'ERROR',
          status: r.statusCode);
    }
    return j;
  }
}

