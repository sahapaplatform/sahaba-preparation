// اختبارات AppCubit: اللغة بتتغيّر من الـnotifier، والباقى بيفضل زى ما هو.
import 'package:flutter_test/flutter_test.dart';

import 'package:restaurant/app/app_cubit.dart';
import 'package:restaurant/core/constants/i18n.dart' as app;

void main() {
  setUp(() {
    app.T.lang = 'ar';
    app.langNotifier.value = 'ar';
  });

  test('الحالة الأولية بتاخد اللغة والمتجر', () {
    final c = AppCubit(activated: true, restaurantName: 'مطعم النور');
    expect(c.state.lang, 'ar');
    expect(c.state.activated, isTrue);
    expect(c.state.restaurantName, 'مطعم النور');
  });

  test('تغيير اللغة من الـnotifier بيوصل للحالة', () async {
    final c = AppCubit(activated: false);
    final seen = <String>[];
    final sub = c.stream.listen((s) => seen.add(s.lang));
    app.langNotifier.value = 'en';
    await Future<void>.delayed(Duration.zero);
    expect(seen, ['en']);
    expect(c.state.activated, isFalse);
    await sub.cancel();
    await c.close();
  });

  test('setLang بيغيّر اللغة فى الكيوبت وفى T', () async {
    final c = AppCubit(activated: false);
    c.setLang('en');
    await Future<void>.delayed(Duration.zero);
    expect(c.state.lang, 'en');
    expect(app.T.lang, 'en');
    await c.close();
  });
}
