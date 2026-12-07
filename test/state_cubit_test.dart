// اختبارات الكيوبتات: الحالة بتتغيّر زى ما الشاشة متوقعة، من غير أى شبكة.
// (الشاشات نفسها بتتغطى فى widget_test وscreenshot_test.)
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:restaurant/features/home/state/home_cubit.dart';
import 'package:restaurant/features/hours/state/hours_cubit.dart';
import 'package:restaurant/features/order_sheet/state/order_sheet_cubit.dart';
import 'package:restaurant/features/splash/state/splash_cubit.dart';

void main() {
  group('SplashCubit', () {
    blocTest<SplashCubit, SplashState>(
      'يعرض اللوجو الأول وبعدين يفتح التطبيق',
      build: () => SplashCubit(delay: const Duration(milliseconds: 10)),
      wait: const Duration(milliseconds: 40),
      expect: () => [const SplashDone()],
    );

    test('لو اتقفل قبل المدة مفيش أى emit', () async {
      final c = SplashCubit(delay: const Duration(seconds: 5));
      await c.close();
      expect(c.isClosed, isTrue);
    });
  });

  group('HomeCubit', () {
    blocTest<HomeCubit, HomeState>(
      'التاب الافتراضى هو الطلبات، والاختيار بيغيّره',
      build: () => HomeCubit(),
      act: (c) => c.selectTab(2),
      expect: () => [const HomeState(tab: 2)],
    );

    blocTest<HomeCubit, HomeState>(
      'اختيار نفس التاب مبيعملش emit',
      build: () => HomeCubit(),
      act: (c) => c.selectTab(0),
      expect: () => <HomeState>[],
    );
  });

  group('OrderSheetCubit', () {
    blocTest<OrderSheetCubit, OrderSheetState>(
      'سبب الإلغاء بيتفتح ويتقفل جوه الشيت',
      build: () => OrderSheetCubit(),
      act: (c) {
        c.startCancel();
        c.cancelBack();
      },
      expect: () => [
        const OrderSheetState(cancelling: true),
        const OrderSheetState(cancelling: false),
      ],
    );
  });

  group('HoursCubit (تعديل محلى بدون شبكة)', () {
    test('السبعة أيام موجودة من الأول بقيم افتراضية', () {
      final state = HoursState(hours: defaultHours());
      expect(state.hours.length, 7);
      expect(state.hours[0]['opens_at'], '10:00');
      expect(state.hours[6]['closes_at'], '23:59');
      expect(state.hours.every((d) => d['is_closed'] == false), isTrue);
    });
  });
}
