import 'dart:async';
import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';
import 'i18n.dart';
import 'push.dart';
import 'theme.dart';
import 'screens/activate.dart';
import 'screens/home.dart';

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
        colorSchemeSeed: kBrand,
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
