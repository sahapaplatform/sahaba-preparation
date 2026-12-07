import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

/// إعداد مشترك لكل تستات المشروع.
///
/// الـgoldens بتترسم على أجهزة مختلفة (جهاز التطوير وGitHub Actions)،
/// والـantialiasing بينهم بيفرق بكام بكسل. النسبة المسموحة صغيرة (٠.٢٪) عشان
/// تمتص الفرق ده بس؛ أى تغيير بصرى حقيقي بيعدّيها بكتير.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  final base = goldenFileComparator as LocalFileComparator;
  // LocalFileComparator بياخد ملف التست نفسه ويحسب منه الفولدر، فبنبعتله
  // مسار جوّه نفس الفولدر عشان الـbasedir يطلع زى الافتراضى بالظبط.
  goldenFileComparator = _TolerantGoldenComparator(
      base.basedir.resolve('_goldens.dart'),
      tolerance: 0.002);
  await testMain();
}

class _TolerantGoldenComparator extends LocalFileComparator {
  _TolerantGoldenComparator(super.basedir, {required this.tolerance});

  final double tolerance;

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final result = await GoldenFileComparator.compareLists(
        imageBytes, await getGoldenBytes(golden));
    final diff = result.diffPercent;
    if (diff <= tolerance) {
      if (diff > 0) {
        debugPrint('golden ${golden.path}: فرق '
            '${(diff * 100).toStringAsFixed(3)}% — جوه النسبة المسموحة');
      }
      return true;
    }
    // فرق حقيقي: المقارنة الافتراضية بتكتب ملفات الفشل وترمي الخطأ.
    return super.compare(imageBytes, golden);
  }
}
