import 'dart:convert';

import 'package:android_intent_plus/android_intent.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';

// In-app update check for APKs installed outside Google Play.
// Reads a tiny public version.json, compares the installed build number and
// shows an Arabic prompt that opens the APK download link. Silent on any
// failure: a failed check must never show an error to the restaurant.
class Updater {
  static const url = 'https://menue-df707.web.app/version.json';
  static bool _shown = false;

  static Future<void> check(BuildContext context) async {
    if (kIsWeb || _shown) return;
    try {
      final info = await PackageInfo.fromPlatform();
      final mine = int.tryParse(info.buildNumber) ?? 0;
      final r = await http
          .get(Uri.parse('$url?t=${DateTime.now().millisecondsSinceEpoch}'))
          .timeout(const Duration(seconds: 8));
      if (r.statusCode != 200) return;
      final j = jsonDecode(r.body) as Map<String, dynamic>;
      final latest = (j['versionCode'] as num?)?.toInt() ?? 0;
      final minCode = (j['minVersionCode'] as num?)?.toInt() ?? 0;
      final apk = (j['apkUrl'] ?? '').toString();
      if (latest <= mine || apk.isEmpty) return;
      final force = mine < minCode;
      final notes = (j['notesAr'] ?? '').toString();
      if (!context.mounted) return;
      _shown = true;
      await showDialog(
        context: context,
        barrierDismissible: !force,
        builder: (ctx) => PopScope(
          canPop: !force,
          child: AlertDialog(
            title: const Text('تحديث جديد متاح'),
            content: Text(force
                ? 'لازم تحدّث التطبيق عشان يكمل شغل. ${notes.isEmpty ? '' : '\n$notes'}'
                : 'فيه نسخة أحدث من التطبيق. ${notes.isEmpty ? '' : '\n$notes'}'),
            actions: [
              if (!force)
                TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('لاحقاً')),
              FilledButton(
                  onPressed: () async {
                    await AndroidIntent(action: 'action_view', data: apk)
                        .launch();
                  },
                  child: const Text('تحديث الآن')),
            ],
          ),
        ),
      );
    } catch (_) {}
  }
}
