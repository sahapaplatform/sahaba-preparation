// السيرفر بيرجّع order_number كنص ("330") مش رقم — اتأكدنا من ده على اللايف.
// السلوك متسجّل هنا عشان محدش يفترض إنه رقم بعدين؛ الشاشة بتعرضه زي ما هو.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:restaurant/core/constants/i18n.dart';
import 'package:restaurant/features/orders/presentation/order_card.dart';

Map<String, dynamic> _order(dynamic number) => {
      'id': 'o1',
      'order_number': number,
      'status': 'new',
      'order_type': 'pickup',
      'payment_method': 'cash',
      'payment_status': 'unpaid',
      'customer_name': 'اختبار',
      'customer_phone': '01115184172',
      'items': <dynamic>[],
      'subtotal': '95',
      'service_fee': '4.8',
      'delivery_fee': '0',
      'total': '99.8',
      'created_at': '2026-12-07T16:56:29Z',
    };

Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  setUp(() => T.lang = 'ar');
  tearDown(() => T.lang = 'ar');

  for (final n in <dynamic>['330', 330]) {
    testWidgets('order_number ($n) بيتعرض زي ما هو', (tester) async {
      await tester.pumpWidget(_wrap(OrderCard(
        o: _order(n),
        onAct: (id, a, {reason, pickupCode}) async {},
        onChanged: ({bool quiet = false}) async {},
      )));
      expect(find.text('#330'), findsOneWidget);
    });
  }
}
