import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/i18n.dart';
import '../../../core/theme/theme.dart';
import '../state/splash_cubit.dart';

// Branded splash: logo and name on the brand background for a moment, then a
// fade into the app. Orders are already loading behind it (cached list paints
// at once), so this never delays real work by more than ~1 second.
class SplashGate extends StatelessWidget {
  final Widget child;
  const SplashGate({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => SplashCubit(),
      child: BlocBuilder<SplashCubit, SplashState>(
        builder: (context, state) => AnimatedSwitcher(
          duration: const Duration(milliseconds: 350),
          child: state is SplashDone
              ? KeyedSubtree(key: const ValueKey('app'), child: child)
              : Scaffold(
                  key: const ValueKey('splash'),
                  backgroundColor: Colors.white,
                  body: Center(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Image.asset('assets/logo.png', height: 130),
                      const SizedBox(height: 22),
                      Text(T.s('app_name'),
                          style: const TextStyle(
                              fontSize: AppText.fs18,
                              fontWeight: FontWeight.w800,
                              color: kInk)),
                      const SizedBox(height: 26),
                      const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                              strokeWidth: 2.4, color: kBrand)),
                    ]),
                  ),
                ),
        ),
      ),
    );
  }
}
