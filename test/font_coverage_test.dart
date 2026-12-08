// حارس على خطوط التطبيق: كل حرف ممكن يظهر في الشاشة لازم يكون موجود في خط
// من الخطوط المشحونة (عربي + fallback لاتيني)، مش في خط النظام ولا في خط
// بينزّل من الإنترنت وقت التشغيل.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:restaurant/core/theme/app_theme.dart';

const _arabic = 'assets/fonts/NotoSansArabic-Regular.ttf';
const _latin = 'assets/fonts/Roboto-Regular.ttf';
const _latinBold = 'assets/fonts/Roboto-Bold.ttf';

/// ASCII كله (حروف لاتيني، أرقام، أقواس [] ()، # % / :) + Latin-1
/// + علامات الترقيم اللي التطبيق بيكتبها.
final Set<int> _required = {
  for (var c = 0x20; c <= 0x7E; c++) c,
  for (var c = 0xA0; c <= 0xFF; c++) c,
  0x2026,
  0x2013, 0x2014,
  0x2022,
  0x2018, 0x2019, 0x201C, 0x201D,
  0x2212,
};

/// كل الـcodepoints في جدول cmap (فورمات 4 و12).
Set<int> cmapOf(String path) {
  final b = File(path).readAsBytesSync();
  int u16(int o) => (b[o] << 8) | b[o + 1];
  int u32(int o) => (b[o] << 24) | (b[o + 1] << 16) | (b[o + 2] << 8) | b[o + 3];

  final numTables = u16(4);
  var cmapOff = -1;
  for (var i = 0; i < numTables; i++) {
    final rec = 12 + i * 16;
    if (String.fromCharCodes(b.sublist(rec, rec + 4)) == 'cmap') {
      cmapOff = u32(rec + 8);
      break;
    }
  }
  if (cmapOff < 0) throw StateError('مفيش cmap في $path');

  final out = <int>{};
  final n = u16(cmapOff + 2);
  for (var i = 0; i < n; i++) {
    final rec = cmapOff + 4 + i * 8;
    final off = cmapOff + u32(rec + 4);
    final format = u16(off);
    if (format == 4) {
      final segX2 = u16(off + 6);
      final segs = segX2 ~/ 2;
      final endOff = off + 14;
      final startOff = endOff + segX2 + 2;
      for (var s = 0; s < segs; s++) {
        final end = u16(endOff + s * 2);
        final start = u16(startOff + s * 2);
        if (start == 0xFFFF) continue;
        for (var c = start; c <= end; c++) {
          out.add(c);
        }
      }
    } else if (format == 12) {
      final groups = u32(off + 12);
      for (var g = 0; g < groups; g++) {
        final go = off + 16 + g * 12;
        final start = u32(go);
        final end = u32(go + 4);
        for (var c = start; c <= end; c++) {
          out.add(c);
        }
      }
    }
  }
  return out;
}

void main() {
  test('الخطوط المشحونة بتغطي العربي والأقواس واللاتيني', () {
    final arabic = cmapOf(_arabic);
    final latin = cmapOf(_latin);
    final union = {...arabic, ...latin};

    final missing = _required.where((c) => !union.contains(c)).toList()..sort();
    expect(missing, isEmpty,
        reason: 'الحروف دي مش في أي خط مشحون وهتطلع مربعات: '
            '${missing.map((c) => '${String.fromCharCode(c)} (U+${c.toRadixString(16)})').join(', ')}');

    for (final c in [0x5B, 0x5D, 0x28, 0x29, 0x23, 0x2F, 0xD7]) {
      expect(latin.contains(c), isTrue,
          reason: 'الرمز ${String.fromCharCode(c)} ناقص من خط الـfallback');
    }
    for (final c in [0x062C, 0x0628, 0x0660, 0x0661]) {
      expect(arabic.contains(c), isTrue, reason: 'حرف عربي/رقم عربي ناقص من الخط العربي');
    }
  });

  test('الثيم بيستخدم الخطوط المشحونة، ومفيش اعتماد على خط النظام', () {
    expect(kFontFamily, 'NotoSansArabic');
    expect(kFontFamily, isNot('sans'));
    expect(kFontFallback, contains('Roboto'));

    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec.contains('family: $kFontFamily'), isTrue,
        reason: 'الخط العربي مش متسجل في pubspec، فمش هيتضمّن في البناء');
    expect(pubspec.contains('asset: $_arabic'), isTrue);
    expect(pubspec.contains('family: Roboto'), isTrue,
        reason: 'خط الـfallback مش متسجل، فالأقواس واللاتيني هيطلعوا مربعات');
    expect(pubspec.contains('asset: $_latin'), isTrue);
    expect(File(_latinBold).existsSync(), isTrue);
    expect(File('assets/fonts/Roboto_LICENSE.txt').existsSync(), isTrue);
  });
}
