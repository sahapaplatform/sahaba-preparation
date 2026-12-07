import 'dart:async';
import 'package:flutter/material.dart';

import '../core/i18n.dart';
import '../core/theme.dart';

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
