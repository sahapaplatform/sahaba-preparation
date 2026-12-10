// طلب #448: ورقة تفاصيل الطلب المفتوحة في التحضير فضلت «جديد» بزرّي
// تأكيد/إلغاء بعد ما العميل لغى الطلب من صفحته (١:٥٩). السبب إن الشيت كان
// بيتفتح بسنابشوت من الكارت ومش بيقرا القائمة الحية، فحدث الـrealtime شال
// الطلب من القائمة والورقة فضلت زي ما هي.
//
// التيستات دي بتثبت السلوك المطلوب:
// ١) الطلب الحالى بيتقرا من القائمة، والأزرار بتتبع حالته.
// ٢) الطلب اختفى لأن العميل لغاه → الورقة تقفل نفسها + سنيكبار.
// ٣) الطلب اختفى لأنه خرج من نافذة التحميل/التاب → قراءة بس + بانر.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:restaurant/app/nav_key.dart';
import 'package:restaurant/core/constants/i18n.dart';
import 'package:restaurant/features/order_sheet/presentation/order_sheet.dart';
import 'package:restaurant/features/orders/state/orders_cubit.dart';

import 'fake_order_sheet_source.dart';

Map<String, dynamic> _order(String id, {String status = 'new'}) => {
      'id': id,
      'status': status,
      'order_number': 448,
      'order_type': 'pickup',
      'created_at': '2026-12-09T23:44:17Z',
      'payment_method': 'cash',
      'payment_status': 'pending',
      'customer_name': 'عميل',
      'customer_phone': '01000000000',
      'subtotal': 100,
      'total': 100,
      'items': const [],
    };

Future<void> _openSheet(
    WidgetTester tester, FakeOrderSheetSource cubit, Map<String, dynamic> o) async {
  await tester.pumpWidget(MaterialApp(
    navigatorKey: navKey,
    home: Scaffold(
      body: Builder(
        builder: (ctx) => TextButton(
          onPressed: () => showModalBottomSheet(
            context: ctx,
            isScrollControlled: true,
            builder: (_) => OrderSheet(
              cubit: cubit,
              o: o,
              onAct: (id, action, {String? reason, String? pickupCode}) async {},
              onChanged: ({bool quiet = false}) async {},
            ),
          ),
          child: const Text('open'),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => T.lang = 'ar');
  tearDown(() => T.lang = 'ar');

  test('سجل الإلغاء بيفرّق بين إلغاء وخروج عادى من القائمة', () {
    final g = GoneOrders();
    g.mark('a', 'cancelled');
    expect(g.isGone('a'), isTrue);
    // حالة مش إغلاق: مش بتتسجل، والطلب يفضل «مش ملغي».
    g.mark('b', 'confirmed');
    expect(g.isGone('b'), isFalse);
    // رجع القائمة بحالة أحدث → السجل بيتمسح.
    g.keep(['a']);
    expect(g.isGone('a'), isFalse);
  });

  testWidgets('الورقة بتقرا الحالة الحية: new → confirmed بيغيّر الزرار',
      (tester) async {
    final cubit = FakeOrderSheetSource([_order('o1')]);
    addTearDown(cubit.close);
    await _openSheet(tester, cubit, _order('o1'));

    expect(find.text(T.s('confirm')), findsOneWidget);

    cubit.setOrders([_order('o1', status: 'confirmed')]);
    await tester.pumpAndSettle();

    expect(find.text(T.s('confirm')), findsNothing);
    expect(find.text(T.s('start_prep')), findsOneWidget);
  });

  testWidgets('العميل لغى الطلب: الورقة بتقفل نفسها وبتقول ليه', (tester) async {
    final cubit = FakeOrderSheetSource([_order('o1')]);
    addTearDown(cubit.close);
    await _openSheet(tester, cubit, _order('o1'));
    expect(find.byType(OrderSheet), findsOneWidget);

    // نفس اللى بيحصل فى الكيوبت الحقيقى: الحدث اللحظى بيسجل الإلغاء ويشيل الطلب.
    cubit.gone.add('o1');
    cubit.setOrders([]);
    await tester.pumpAndSettle();

    expect(find.byType(OrderSheet), findsNothing);
    expect(find.text(T.s('confirm')), findsNothing);
    expect(find.text(T.s('order_cancelled_snack')), findsOneWidget);
  });

  testWidgets('الطلب خرج من القائمة من غير إلغاء: قراءة بس + بانر',
      (tester) async {
    final cubit = FakeOrderSheetSource([_order('o1')]);
    addTearDown(cubit.close);
    await _openSheet(tester, cubit, _order('o1'));

    cubit.setOrders([]);
    await tester.pumpAndSettle();

    expect(find.byType(OrderSheet), findsOneWidget);
    expect(find.text(T.s('state_changed_banner')), findsOneWidget);
    expect(find.text(T.s('confirm')), findsNothing);
    expect(find.text(T.s('cancel')), findsNothing);
  });
}
