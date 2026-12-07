import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/constants/i18n.dart';
import './nav_key.dart';
import '../core/theme/theme.dart';
import '../features/activate/presentation/activate.dart';
import '../features/home/presentation/home.dart';
import '../features/splash/presentation/splash_gate.dart';
import './app_cubit.dart';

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
    return BlocProvider(
      create: (_) =>
          AppCubit(activated: activated, restaurantName: restaurantName),
      child: BlocBuilder<AppCubit, AppState>(
        builder: (context, app) => MaterialApp(
          navigatorKey: navKey,
          debugShowCheckedModeBanner: false,
          title: T.s('app_name'),
          locale: Locale(app.lang),
          builder: (ctx, child) => Directionality(
            textDirection:
                app.lang == 'ar' ? TextDirection.rtl : TextDirection.ltr,
            child: child!,
          ),
          theme: buildAppTheme(),
          home: SplashGate(
            child: app.activated
                ? HomeScreen(
                    restaurantName: app.restaurantName ?? '',
                    cachedOrders: cachedOrders)
                : const ActivateScreen(),
          ),
        ),
      ),
    );
  }
}
