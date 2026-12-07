import 'package:android_intent_plus/android_intent.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/i18n.dart';
import '../../../core/services/push.dart';
import '../../../core/services/updater.dart';

// ===================== settings tiles: native only =====================
// These tiles drive Android notification channels, the alarm test and system
// intents, so the web build never compiles them (conditional import in
// settings.dart).

// Readable Arabic label/value rows for the notification diagnostics dialog.
// Kept as its own widget so the dialog is testable without Firebase.
class PushDiagRows extends StatelessWidget {
  final List<List<String>> rows;
  const PushDiagRows({super.key, required this.rows});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final r in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${r[0]}:',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(width: AppSpacing.s8),
                Expanded(
                  child: Text(r[1],
                      style:
                          const TextStyle(fontSize: AppText.fs13_5, height: 1.35)),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

List<Widget> nativeSettingsTiles(BuildContext context, void Function() refresh) => [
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
          refresh();
        },
      ),
      ListTile(
        leading: const Icon(Icons.info_outline),
        title: Text(T.s('push_diag_title')),
        subtitle: Text(fcmConfigLine()),
        onTap: () async {
          final rows = fcmDiagRows();
          if (!context.mounted) return;
          await showDialog<void>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: Text(T.s('push_diag_title')),
              content: PushDiagRows(rows: rows),
              actions: [
                TextButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: Text(T.s('back'))),
              ],
            ),
          );
        },
      ),
      ListTile(
        leading: const Icon(Icons.system_update_alt),
        title: Text(T.s('app_update')),
        subtitle: Text(T.s('app_update_sub')),
        onTap: () => Updater.checkManual(context),
      ),
      ListTile(
        leading: const Icon(Icons.volume_up),
        title: Text(T.s('alarm_test')),
        subtitle: Text(T.s('alarm_test_sub')),
        onTap: () async {
          // A blocked notification permission makes the local alarm silent;
          // say that plainly instead of letting it look like a broken alarm.
          final enabled = await notifPermGranted();
          if (!enabled) {
            if (!context.mounted) return;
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
                                'app.sahaba.preparation'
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
          await requestNotifPerm();
        },
      ),
      ListTile(
        leading: const Icon(Icons.phonelink_lock),
        title: Text(T.s('fullscreen')),
        subtitle: Text(T.s('fullscreen_sub')),
        onTap: () async {
          await requestFullScreenPerm();
        },
      ),
      ListTile(
        leading: const Icon(Icons.battery_saver),
        title: Text(T.s('battery')),
        subtitle: Text(T.s('battery_sub')),
        onTap: () async {
          const intent = AndroidIntent(
            action: 'android.settings.REQUEST_IGNORE_BATTERY_OPTIMIZATIONS',
            data: 'package:app.sahaba.preparation',
          );
          await intent.launch();
        },
      ),
    ];
