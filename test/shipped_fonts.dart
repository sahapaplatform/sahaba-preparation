// تحميل الخطوط اللي التطبيق بيشحنها فعلًا (pubspec) في الاختبارات.
//
// قبل كده الشاشات كانت بتحمّل خط اختبار باسم 'TestArabic' وبتغيّر الثيم ليه،
// فالـgoldens كانت بتعدّي والتطبيق الحقيقي بيطلع مربعات (خط النظام مفيهوش
// عربي على الويب، وكان بينزّل Noto من الإنترنت وقت التشغيل).
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> loadShippedFonts() async {
  Future<void> family(String name, List<String> paths) async {
    final loader = FontLoader(name);
    for (final p in paths) {
      final bytes = File(p).readAsBytesSync();
      loader.addFont(Future<ByteData>.value(ByteData.view(bytes.buffer)));
    }
    await loader.load();
  }

  await family('NotoSansArabic', ['assets/fonts/NotoSansArabic-Regular.ttf']);
  await family('Roboto', [
    'assets/fonts/Roboto-Regular.ttf',
    'assets/fonts/Roboto-Bold.ttf',
  ]);

  // الأيقونات: مش بتتحمّل لوحدها في وضع الـgolden.
  final flutterRoot = Platform.environment['FLUTTER_ROOT'] ?? '/tmp/flutter';
  final icons = File('$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (icons.existsSync()) {
    await family('MaterialIcons', [icons.path]);
  }
}
