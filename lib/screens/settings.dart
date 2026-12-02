import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api.dart';
import '../i18n.dart';
import '../push.dart';
import 'activate.dart';
import 'home.dart';
import 'blocked_phones.dart';
import 'settings_web.dart' if (dart.library.io) 'settings_native.dart';

// ===================== settings =====================
// Push/alarm/battery tiles live in settings_native.dart (Android); the web
// build swaps in an empty list via the conditional import above.

class SettingsScreen extends StatefulWidget {
  final String restaurantName;
  const SettingsScreen({super.key, required this.restaurantName});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(T.s('settings'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        ListTile(
          leading: const Icon(Icons.store),
          title: Text(widget.restaurantName),
        ),
        ...nativeSettingsTiles(context, () {
          if (mounted) setState(() {});
        }),
        ListTile(
          leading: const Icon(Icons.block),
          title: Text(T.s('blocked_list')),
          onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const BlockedPhonesScreen())),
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
            await unregisterPushToken();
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
