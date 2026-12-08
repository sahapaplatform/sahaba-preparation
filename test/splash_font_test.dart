// حارس: النص العربي في شاشة التحميل بيترسم في المتصفح قبل ما Flutter يشتغل،
// فلو اتساب على خط الجهاز بيطلع مربعات على أي جهاز مفيهوش خط عربي (لينكس/CI،
// أو ويندوز نضيف). لازم @font-face على خط مقصوص مضمّن مع التطبيق على نفس
// الدومين، وشاشة التحميل تستخدمه هي ورسايل الخطأ اللي بتتكتب من splash.js.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _font = 'web/fonts/splash-arabic.ttf';

/// كل الـcodepoints في جدول cmap (فورمات 4 و12).
Set<int> _cmapOf(String path) {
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
      final deltaOff = startOff + segX2;
      final rangeOff = deltaOff + segX2;
      for (var s = 0; s < segs; s++) {
        final end = u16(endOff + s * 2);
        final start = u16(startOff + s * 2);
        final delta = u16(deltaOff + s * 2);
        final ro = u16(rangeOff + s * 2);
        for (var c = start; c <= end && c != 0xFFFF; c++) {
          int g;
          if (ro == 0) {
            g = (c + delta) & 0xFFFF;
          } else {
            final gi = rangeOff + s * 2 + ro + (c - start) * 2;
            if (gi + 1 >= b.length) continue;
            g = u16(gi);
            if (g != 0) g = (g + delta) & 0xFFFF;
          }
          if (g != 0) out.add(c);
        }
      }
    } else if (format == 12) {
      final groups = u32(off + 12);
      for (var g = 0; g < groups; g++) {
        final o = off + 16 + g * 12;
        final start = u32(o);
        final end = u32(o + 4);
        for (var c = start; c <= end; c++) {
          out.add(c);
        }
      }
    }
  }
  return out;
}

/// الحروف اللي شاشة التحميل بترسمها فعلًا: نص الصفحة (من غير الكومنتات) +
/// أي نص بيتكتب من splash.js.
Set<int> _neededRunes(String html, String js) {
  final body = html.substring(html.indexOf('<body'), html.indexOf('</body>'));
  final clean = body.replaceAll(RegExp(r'<!--.*?-->', dotAll: true), '');
  final jsText = js
      .split('\n')
      .where((l) => l.contains('textContent'))
      .join('\n');
  return {...clean.runes, ...jsText.runes}.where((r) => r > 0x7F).toSet();
}

void main() {
  test('@font-face للعربي موجود وبيشاور على خط من نفس الدومين', () {
    final html = File('web/index.html').readAsStringSync();
    expect(html.contains('@font-face'), isTrue,
        reason: 'مفيش @font-face — النص العربي هيعتمد على خط الجهاز ويطلع مربعات');
    expect(html.contains("font-family: 'SahabaSplash'"), isTrue,
        reason: 'اسم عيلة الخط في @font-face مش SahabaSplash');
    expect(html.contains("url('fonts/splash-arabic.ttf')"), isTrue,
        reason: 'الخط لازم يتحمّل من ملف مع التطبيق على نفس الدومين');
    final face = html.substring(
        html.indexOf('@font-face'), html.indexOf('}', html.indexOf('@font-face')));
    expect(face.contains('http'), isFalse,
        reason: 'الخط لازم يكون من نفس الدومين، مش CDN خارجي زي gstatic');
    expect(File(_font).existsSync(), isTrue,
        reason: '$_font مش موجود — الشاشة هتقع على خط الجهاز');
  });

  test('شاشة التحميل بتستخدم الخط المقصوص', () {
    final html = File('web/index.html').readAsStringSync();
    expect(html.contains('id="sahaba-loading"'), isTrue,
        reason: 'مفيش شاشة تحميل في index.html');
    final at = html.indexOf('id="sahaba-loading"');
    final tag = html.substring(at, html.indexOf('>', at));
    expect(tag.contains("'SahabaSplash'"), isTrue,
        reason: 'شاشة التحميل مش بتستخدم SahabaSplash في font-family');
  });

  test('الخط المقصوص بيغطي كل حرف عربي في الشاشة ورسايل الخطأ', () {
    final html = File('web/index.html').readAsStringSync();
    final js = File('web/splash.js').readAsStringSync();
    final needed = _neededRunes(html, js);
    expect(needed, isNotEmpty, reason: 'مفيش نص عربي؟');

    final covered = _cmapOf(_font);
    final missing = needed.where((r) => !covered.contains(r)).toList();
    expect(missing, isEmpty,
        reason: 'الحروف دي مش في الخط المقصوص: ${missing.map(String.fromCharCode).join()}'
            ' — أعد توليد $_font بالحروف الجديدة');
  });
}
