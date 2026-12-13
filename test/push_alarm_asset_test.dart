// حارس: نغمة تنبيه الطلبات على الويب لازم تاخد مسارها من AssetManifest.
// البناء بيطلع بـ--web-content-hash فاسم الملف في البناء بيبقى
// order_alarm.<hash>.mp3، وأي مسار أصول مكتوب بالإيد بيرجع index.html
// (rewrite على Firebase) بدل الملف — يعني الأوديو مايتحمّلش والنغمة متشتغلش
// والطلب الجديد يدخل من غير صوت.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('الأوديو بياخد مساره من assetManager مش نص مكتوب بالإيد', () {
    final src = File('lib/core/services/push_web.dart').readAsStringSync();
    expect(
      src.contains('ui_web.assetManager.getAssetUrl'),
      isTrue,
      reason: 'push_web.dart لازم يحل مسار النغمة من AssetManifest',
    );
    expect(
      RegExp(r"""AudioElement\(\s*['"]assets/""").hasMatch(src),
      isFalse,
      reason: 'مفيش AudioElement بمسار أصول مكتوب بالإيد — البناء بيهشّ الأسماء',
    );
  });

  test('ملف النغمة متسجّل في pubspec وموجود', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec.contains('- assets/order_alarm.mp3'), isTrue);
    expect(File('assets/order_alarm.mp3').existsSync(), isTrue);
  });
}
