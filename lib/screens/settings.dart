import 'package:flutter/material.dart';
import 'package:android_intent_plus/android_intent.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api.dart';
import '../i18n.dart';
import '../push.dart';
import 'activate.dart';
import 'home.dart';
import 'blocked_phones.dart';

// ===================== settings / subscription =====================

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
        ListTile(
          leading: const Icon(Icons.sync),
          title: Text(T.s('push_status_title')),
          subtitle: FutureBuilder<String?>(
            future: SharedPreferences.getInstance()
                .then((p) => p.getString('push_status') ?? T.s('push_status_none')),
            builder: (_, snap) => Text(snap.data ?? '...'),
          ),
          onTap: () async {
            // Re-register, then refresh this tile in place (pushReplacement
            // used to replace the whole HomeScreen and strand the user).
            await registerPushToken(manual: true);
            if (mounted) setState(() {});
          },
        ),
        ListTile(
          leading: const Icon(Icons.block),
          title: Text(T.s('blocked_list')),
          onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const BlockedPhonesScreen())),
        ),
        ListTile(
          leading: const Icon(Icons.info_outline),
          title: Text(T.s('push_diag_title')),
          subtitle: Text(fcmConfigLine()),
        ),
        ListTile(
          leading: const Icon(Icons.volume_up),
          title: Text(T.s('alarm_test')),
          subtitle: Text(T.s('alarm_test_sub')),
          onTap: () async {
            // A blocked notification permission makes the local alarm silent;
            // say that plainly instead of letting it look like a broken alarm.
            final android = flutterLocalNotifications
                .resolvePlatformSpecificImplementation<
                    AndroidFlutterLocalNotificationsPlugin>();
            var enabled = await android?.areNotificationsEnabled() ?? true;
            if (!enabled) {
              await android?.requestNotificationsPermission();
              enabled = await android?.areNotificationsEnabled() ?? true;
            }
            if (!enabled) {
              if (!mounted) return;
              await showDialog<void>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: Text(T.s('notif_perm')),
                  content: Text(T.s('notif_blocked')),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        child: Text(T.s('back'))),
                    FilledButton(
                        onPressed: () async {
                          Navigator.of(ctx).pop();
                          await const AndroidIntent(
                            action:
                                'android.settings.APP_NOTIFICATION_SETTINGS',
                            arguments: {
                              'android.provider.extra.APP_PACKAGE':
                                  'app.menue.restaurant'
                            },
                          ).launch();
                        },
                        child: Text(T.s('open_settings'))),
                  ],
                ),
              );
              return;
            }
            await ringOrderAlarm(T.s('alarm_test_title'),
                T.s('alarm_test_body'),
                id: 999999, repeats: 15, payload: 'test');
          },
        ),
        ListTile(
          leading: const Icon(Icons.notifications_active),
          title: Text(T.s('notif_perm')),
          subtitle: Text(T.s('notif_perm_sub')),
          onTap: () async {
            await flutterLocalNotifications
                .resolvePlatformSpecificImplementation<
                    AndroidFlutterLocalNotificationsPlugin>()
                ?.requestNotificationsPermission();
          },
        ),
        ListTile(
          leading: const Icon(Icons.battery_saver),
          title: Text(T.s('battery')),
          subtitle: Text(T.s('battery_sub')),
          onTap: () async {
            const intent = AndroidIntent(
              action: 'android.settings.REQUEST_IGNORE_BATTERY_OPTIMIZATIONS',
              data: 'package:app.menue.restaurant',
            );
            await intent.launch();
          },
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
            try {
              final t = await FirebaseMessaging.instance.getToken();
              if (t != null) {
                await Api.call('DELETE', 'app/push-token',
                    body: {'fcm_token': t});
              }
            } catch (_) {}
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
