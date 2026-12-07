import 'dart:async';
import 'dart:convert';
import 'dart:ui' show PlatformDispatcher;
import 'package:flutter/material.dart';

import './core/theme/app_spacing.dart';
import './core/theme/app_text.dart';
import 'package:shared_preferences/shared_preferences.dart';

import './app/app.dart';
import './core/di/locator.dart';
import './core/network/api.dart';
import './core/constants/i18n.dart';
import './core/services/push.dart';
import './core/services/secure_store.dart';
import './core/theme/theme.dart';

export './app/app.dart';
export './features/splash/presentation/splash_gate.dart';

// ===================== app =====================

Future<void> main() async {
  // Nothing raw ever reaches the screen: framework and async errors are
  // swallowed (and a broken widget shows a calm Arabic card instead of the
  // red error box).
  FlutterError.onError = (d) => debugPrint('flutter error: ${d.exceptionAsString()}');
  PlatformDispatcher.instance.onError = (e, s) {
    debugPrint('async error: $e');
    return true;
  };
  ErrorWidget.builder = (d) => Material(
        color: Colors.transparent,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.s16),
            child: Text(T.s('err_generic_pull'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: AppText.fs14, color: kMuted)),
          ),
        ),
      );
  WidgetsFlutterBinding.ensureInitialized();
  // تسجيل الـRepos مرة واحدة قبل أى كيوبت.
  setupLocator();
  // One-time migration: tokens saved by older installs in
  // SharedPreferences move to secure storage, then the old keys are deleted.
  await SecureStore.migrateFromPrefs();
  final prefs = await SharedPreferences.getInstance();
  T.lang = prefs.getString('lang') ?? 'ar';
  langNotifier.value = T.lang;
  Api.token = await SecureStore.readToken();
  String? rname = prefs.getString('restaurant_name');
  // Last known orders paint instantly; the network refresh follows behind.
  List<dynamic>? cachedOrders;
  final raw = await SecureStore.readCache();
  if (raw != null) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) cachedOrders = decoded;
    } catch (_) {}
  }
  // First frame must not wait on Firebase/network: push setup runs behind.
  runApp(SahabaApp(
      activated: Api.token != null,
      restaurantName: rname,
      cachedOrders: cachedOrders));
  unawaited(() async {
    try {
      await setupPush();
    } catch (_) {}
    if (Api.token != null) {
      unawaited(Api.extendOnOpen());
      // re-register on every start so a failed first attempt heals itself
      try {
        await registerPushToken();
      } catch (_) {}
    }
  }());
}

