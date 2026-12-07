import 'package:flutter/material.dart';

import '../core/constants/i18n.dart';
import './nav_key.dart';
import '../core/theme/theme.dart';
import '../features/activate/presentation/activate.dart';
import '../features/home/presentation/home.dart';
import '../features/splash/presentation/splash_gate.dart';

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
