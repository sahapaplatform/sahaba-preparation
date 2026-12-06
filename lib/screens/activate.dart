import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api.dart';
import '../secure_store.dart';
import '../i18n.dart';
import '../push.dart';
import 'home.dart';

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
          body: {'code': ctrl.text.trim(), 'app': 'reception'}, auth: false);
      Api.token = j['token'];
      final prefs = await SharedPreferences.getInstance();
      await SecureStore.writeToken(j['token']);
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
          error = e.code == 'INVALID_CODE'
              ? T.s('activate_bad')
              : e.code == 'WRONG_APP_CODE'
                  ? 'الكود ده بتاع تطبيق المتجر — استخدم كود الاستقبال.'
                  : T.errOf(e));
    } catch (e) {
      setState(() => error = T.errOf(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Image.asset('assets/logo.png', height: 120),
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
        ),
      ),
    );
  }
}
