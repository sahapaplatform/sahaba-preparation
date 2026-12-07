import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// حارس التوحيد: مكتبة الماتيريال فى التطبيق واحدة وهى `material_ui`.
///
/// السبب: الـSDK اللى المشروع مثبّت عليه بيعلّم `package:flutter/material.dart`
/// كـ@Deprecated ويقول استخدم `package:material_ui/material_ui.dart` بدالها.
/// لو رجعنا نستورد القديمة، الشكل هيفضل واحد بس الـanalyze هيتلوّن بتحذيرات
/// `deprecated_member_use` فى كل ملف — فمفيش سبب نفعّلها. الاختبار ده بيفشل لو حصل.
void main() {
  test('مفيش ملف بيستورد flutter/material — التوحيد على material_ui', () {
    const banned = 'package:flutter/material.dart';
    final offenders = <String>[];
    for (final dir in ['lib', 'test']) {
      final d = Directory(dir);
      if (!d.existsSync()) continue;
      for (final f in d.listSync(recursive: true)) {
        if (f is! File || !f.path.endsWith('.dart')) continue;
        // الملف ده نفسه فيه النص الممنوع (كثابت)، فبنستثنيه.
        if (f.path.endsWith('library_unification_test.dart')) continue;
        if (f.readAsStringSync().contains(banned)) offenders.add(f.path);
      }
    }
    expect(offenders, isEmpty,
        reason: 'الملفات دى رجعت تستورد $banned: $offenders');
  });

  test('material_ui هى المستوردة فعلاً فى التطبيق', () {
    var count = 0;
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      if (f
          .readAsStringSync()
          .contains('package:material_ui/material_ui.dart')) {
        count++;
      }
    }
    expect(count, greaterThan(25),
        reason: 'المفروض أغلب ملفات lib تستورد material_ui');
  });
}
