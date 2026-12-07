import 'dart:convert';

import 'package:android_intent_plus/android_intent.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';

// In-app update check for APKs installed outside Google Play.
// Reads a tiny public version.json, compares the installed build number and
// shows an Arabic prompt that opens the APK download link. The automatic
// check on startup is silent on any failure: a failed check must never show
// an error to the restaurant. The manual check from Settings answers in
// Arabic either way: up to date, update available, or check failed.
class Updater {
  static const url = 'https://sahaba-preparation-app.web.app/version.json';
  static bool _shown = false;

  static Future<Map<String, dynamic>?> _fetch() async {
    final r = await http
        .get(Uri.parse('$url?t=${DateTime.now().millisecondsSinceEpoch}'))
        .timeout(const Duration(seconds: 8));
    if (r.statusCode != 200) return null;
    return jsonDecode(r.body) as Map<String, dynamic>;
  }

  static Future<int> _myBuild() async {
    final info = await PackageInfo.fromPlatform();
    final raw = int.tryParse(info.buildNumber) ?? 0;
    // Split-per-abi APKs carry an ABI offset in the version code (armeabi
    // +1000, arm64 +2000); compare the shared base build number so both ABIs
    // update correctly against version.json.
    return raw >= 1000 ? raw % 1000 : raw;
  }

  static Future<void> showUpdateDialog(BuildContext context,
      {required bool force, required String notes, required String apk}) async {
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
  }

  static Future<void> check(BuildContext context) async {
    if (kIsWeb || _shown) return;
    try {
      final mine = await _myBuild();
      final j = await _fetch();
      if (j == null) return;
      final latest = (j['versionCode'] as num?)?.toInt() ?? 0;
      final minCode = (j['minVersionCode'] as num?)?.toInt() ?? 0;
      final apk = (j['apkUrl'] ?? '').toString();
      if (latest <= mine || apk.isEmpty) return;
      if (!context.mounted) return;
      _shown = true;
      await showUpdateDialog(context,
          force: mine < minCode,
          notes: (j['notesAr'] ?? '').toString(),
          apk: apk);
    } catch (_) {}
  }

  // Manual check from Settings: always answers in Arabic.
  static Future<void> checkManual(BuildContext context) async {
    try {
      final mine = await _myBuild();
      final j = await _fetch();
      if (j == null) throw StateError('no version info');
      final latest = (j['versionCode'] as num?)?.toInt() ?? 0;
      final minCode = (j['minVersionCode'] as num?)?.toInt() ?? 0;
      final apk = (j['apkUrl'] ?? '').toString();
      if (!context.mounted) return;
      if (latest <= mine || apk.isEmpty) {
        await _resultDialog(context, 'التطبيق محدث لآخر نسخة ✓');
        return;
      }
      _shown = true;
      await showUpdateDialog(context,
          force: mine < minCode,
          notes: (j['notesAr'] ?? '').toString(),
          apk: apk);
    } catch (_) {
      if (!context.mounted) return;
      await _resultDialog(
          context, 'معرفناش نتحقق من التحديث. تأكد من النت وحاول تاني.');
    }
  }

  static Future<void> _resultDialog(BuildContext context, String msg) async {
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تحديث التطبيق'),
        content: Text(msg),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('تمام')),
        ],
      ),
    );
  }
}
