// Golden screenshots of the two screens the merchant asked about: the splash
// with the new general subtitle, and the notifications diagnostics tile and
// dialog in clean Arabic. Golden tests use the Ahem font (tofu for Arabic),
// so a real Arabic font is loaded from test/assets for these renders only.
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:restaurant/core/constants/i18n.dart' as app;
import 'package:restaurant/main.dart' as app;
import 'package:restaurant/features/settings/presentation/settings_native.dart' as app_settings;
import 'package:restaurant/core/services/updater.dart' as app_updater;

Future<void> _loadArabicFont() async {
  final bytes = File('test/assets/NotoSansArabic.ttf').readAsBytesSync();
  final loader = FontLoader('TestArabic')
    ..addFont(Future<ByteData>.value(ByteData.view(bytes.buffer)));
  await loader.load();
  // The test binding does not load the icon font by itself in golden mode.
  final flutterRoot = Platform.environment['FLUTTER_ROOT'] ?? '/tmp/flutter';
  final icons = File('$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf')
      .readAsBytesSync();
  final iconLoader = FontLoader('MaterialIcons')
    ..addFont(Future<ByteData>.value(ByteData.view(icons.buffer)));
  await iconLoader.load();
}

Widget _wrap(Widget child) => MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      builder: (ctx, c) => Directionality(
        textDirection: TextDirection.rtl,
        child: c!,
      ),
      theme: ThemeData(fontFamily: 'TestArabic', useMaterial3: true),
      home: child,
    );

void _phoneView(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 1920);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await _loadArabicFont();
    app.T.lang = 'ar';
    app.langNotifier.value = 'ar';
  });

  testWidgets('splash shows the new general subtitle', (tester) async {
    _phoneView(tester);
    await tester.runAsync(() async {
      await tester.pumpWidget(_wrap(const app.SplashGate(child: SizedBox())));
      await precacheImage(const AssetImage('assets/logo.png'),
          tester.element(find.byType(app.SplashGate)));
    });
    await tester.pump(const Duration(milliseconds: 300));
    await expectLater(
        find.byType(app.SplashGate), matchesGoldenFile('goldens/splash.png'));
  });

  testWidgets('push diagnostics tile and dialog render clean Arabic',
      (tester) async {
    _phoneView(tester);
    // The tile exactly as settings_native.dart builds it; the subtitle is the
    // connected-state string fcmConfigLine() returns on a working phone.
    await tester.pumpWidget(_wrap(Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.sync),
              title: Text(app.T.s('push_status_title')),
              subtitle: const Text('اتسجل بنجاح'),
            ),
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: Text(app.T.s('push_diag_title')),
              subtitle: const Text('الإشعارات متصلة وشغالة'),
            ),
            ListTile(
              leading: const Icon(Icons.system_update_alt),
              title: Text(app.T.s('app_update')),
              subtitle: Text(app.T.s('app_update_sub')),
            ),
            ListTile(
              leading: const Icon(Icons.volume_up),
              title: Text(app.T.s('alarm_test')),
              subtitle: Text(app.T.s('alarm_test_sub')),
            ),
          ],
        ),
      ),
    )));
    await expectLater(find.byType(Scaffold),
        matchesGoldenFile('goldens/settings_diag_tile.png'));

    // The real dialog content widget with the rows a connected phone shows.
    final rows = <List<String>>[
      ['الحالة', 'متصل بخدمة الإشعارات'],
      ['المشروع', 'sahaba-cloud'],
      ['التطبيق', '1:1023456789012:android:abcd1234'],
      ['المفتاح', '\u200E...Xy9kQ2'],
    ];
    await tester.pumpWidget(_wrap(Scaffold(
      body: Center(
        child: AlertDialog(
          title: Text(app.T.s('push_diag_title')),
          content: app_settings.PushDiagRows(rows: rows),
          actions: [
            TextButton(onPressed: () {}, child: Text(app.T.s('back'))),
          ],
        ),
      ),
    )));
    await expectLater(find.byType(Scaffold),
        matchesGoldenFile('goldens/settings_diag_dialog.png'));

    // The real update-available dialog the manual check opens.
    await tester.pumpWidget(_wrap(const Scaffold(
        body: Center(child: Text('تحديث التطبيق')))));
    await tester.pump();
    app_updater.Updater.showUpdateDialog(
      tester.element(find.text('تحديث التطبيق')),
      force: false,
      notes: 'نسخة جديدة 1.1.2: تحسينات في الأداء.',
      apk: 'https://example.com/app.apk',
    );
    await tester.pumpAndSettle();
    await expectLater(find.byType(AlertDialog),
        matchesGoldenFile('goldens/update_dialog.png'));
  });
}
