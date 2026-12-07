import 'dart:async';
import 'dart:convert';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';
import 'secure_store.dart';
import 'i18n.dart';
import 'push.dart';
import 'theme.dart';
import 'screens/activate.dart';
import 'screens/home.dart';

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
            padding: const EdgeInsets.all(16),
            child: Text(T.lang == 'ar' ? 'حصلت مشكلة بسيطة، اسحب الشاشة للتحديث' : 'Something went wrong, pull to refresh',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14, color: kMuted)),
          ),
        ),
      );
  WidgetsFlutterBinding.ensureInitialized();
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

class SahabaApp extends StatelessWidget {
  final bool activated;
  final String? restaurantName;
  final List<dynamic>? cachedOrders;
  const SahabaApp(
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
      theme: buildAppTheme(),
        home: SplashGate(
          child: activated
              ? HomeScreen(
                  restaurantName: restaurantName ?? '',
                  cachedOrders: cachedOrders)
              : const ActivateScreen(),
        ),
      ),
    );
  }
}


// Branded splash: logo and name on the brand background for a moment, then a
// fade into the app. Orders are already loading behind it (cached list paints
// at once), so this never delays real work by more than ~1 second.
class SplashGate extends StatefulWidget {
  final Widget child;
  const SplashGate({super.key, required this.child});
  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate> {
  bool done = false;
  Timer? t;
  @override
  void initState() {
    super.initState();
    t = Timer(const Duration(milliseconds: 1100), () {
      if (mounted) setState(() => done = true);
    });
  }

  @override
  void dispose() {
    t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 350),
      child: done
          ? KeyedSubtree(key: const ValueKey('app'), child: widget.child)
          : Scaffold(
              key: const ValueKey('splash'),
              backgroundColor: Colors.white,
              body: Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Image.asset('assets/logo.png', height: 130),
                  const SizedBox(height: 22),
                  Text(T.s('app_name'),
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w800, color: kInk)),
                  const SizedBox(height: 26),
                  const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.4, color: kBrand)),
                ]),
              ),
            ),
    );
  }
}
