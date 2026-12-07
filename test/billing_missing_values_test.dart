// كارت الحسابات في تطبيق الاستقبال: أي رقم السيرفر مابلغش عنه بيتعرض «مش
// متاح»، مش صفر. الصفر الكذّاب بيقول للتاجر «حسابك متصفي» وهو مش عارف حاجة.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:restaurant/core/constants/i18n.dart' as app;
import 'package:restaurant/features/settings/presentation/billing_card.dart';

Future<void> _pump(WidgetTester t, Map<String, dynamic> bill) async {
  await t.pumpWidget(MaterialApp(
    home: Scaffold(
      body: SingleChildScrollView(
        child: BillingCard(bill: bill, sub: const {'billing_type': 'commission'}),
      ),
    ),
  ));
  await t.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    app.T.lang = 'ar';
    app.langNotifier.value = 'ar';
  });

  testWidgets('رد ناقص: «مش متاح» بدل «الحساب متصفي» و«0.00»', (t) async {
    // سيرفر قديم/رد ناقص: مفيش balance ولا month_total ولا month_totals ولا
    // delivered_orders.
    await _pump(t, <String, dynamic>{});

    expect(find.text('الحساب متصفي'), findsNothing,
        reason: '«متصفي» معناها إننا حسبنا الرصيد وطلع صفر — إحنا مش عارفينه');
    expect(find.text('مش متاح'), findsWidgets);
    expect(find.textContaining('طلبات اتسلمت الشهر ده: مش متاح'), findsOneWidget);
    expect(find.textContaining('تفصيل الحركات'), findsOneWidget);
  });

  testWidgets('رد كامل: الأرقام زي ما هي ومفيش «مش متاح»', (t) async {
    await _pump(t, <String, dynamic>{
      'balance': -92.91,
      'month_total': -92.91,
      'month_totals': {'commission': 92.91},
      'delivered_orders': 11,
      'months': [
        {'month': '2026-12-01', 'total': -92.91},
      ],
      'entries': [
        {
          'id': 'e1',
          'kind': 'commission',
          'amount': -92.91,
          'created_at': '2026-12-02T10:00:00Z',
          'order_number': 1001,
          'period_month': '2026-12-01',
        },
      ],
    });

    expect(find.text('مش متاح'), findsNothing);
    expect(find.text('ليك عند سحابة'), findsOneWidget);
    expect(find.textContaining('طلبات اتسلمت الشهر ده: 11'), findsOneWidget);
  });

  testWidgets('شهر فيه حركات ومفيش له إجمالي: «مش متاح» مش 0.00', (t) async {
    await _pump(t, <String, dynamic>{
      'balance': 0,
      'month_total': 0,
      'delivered_orders': 0,
      // الشهر جاي من غير total، وفيه حركة — يعني الرقم ناقص مش صفر.
      'months': [
        {'month': '2026-12-01'},
      ],
      'entries': [
        {
          'id': 'e1',
          'kind': 'commission',
          'amount': -10,
          'created_at': '2026-12-02T10:00:00Z',
          'period_month': '2026-12-01',
        },
      ],
    });

    expect(find.text('مش متاح'), findsWidgets);
  });
}
