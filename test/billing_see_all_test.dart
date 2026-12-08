// «شوف الكل» في كارت الحسابات: لما الـapi يرجّع صفحة أصغر من العدد الحقيقي،
// الكارت يقول الكام من الكام ويفتح شاشة بكل الحركات. الأرقام نفسها مبتتحسبش هنا.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:restaurant/core/constants/i18n.dart' as app;
import 'package:restaurant/features/settings/presentation/billing_card.dart';

Map<String, dynamic> _entry(int i) => {
      'id': 'e$i',
      'kind': 'commission',
      'amount': -1.5,
      'created_at': '2026-12-0${(i % 7) + 1}T10:00:00Z',
      'order_number': 1000 + i,
      'period_month': '2026-12-01',
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    app.T.lang = 'ar';
    app.langNotifier.value = 'ar';
  });

  final bill = <String, dynamic>{
    'balance': -92.91,
    'month_total': -92.91,
    'month_totals': {'commission': 92.91},
    'delivered_orders': 11,
    'months': [
      {'month': '2026-12-01', 'total': -92.91},
    ],
    'entries': [for (var i = 0; i < 30; i++) _entry(i)],
    'entries_total': 99,
    'entries_has_more': true,
  };
  final sub = <String, dynamic>{'billing_type': 'commission'};

  testWidgets('الكارت بيقول معروض ٣٠ من ٩٩ ويفتح شوف الكل', (tester) async {
    var asked = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: BillingCard(
            bill: bill,
            sub: sub,
            loadPage: (offset) async {
              asked++;
              return (<Map<String, dynamic>>[for (var i = 30; i < 99; i++) _entry(i)], false);
            },
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.textContaining('معروض'), findsOneWidget);
    expect(find.text('شوف الكل'), findsOneWidget);

    await tester.tap(find.text('شوف الكل'));
    await tester.pumpAndSettle();
    expect(asked, 1);
    // العنوان بيقول عدد الحركات اللي اتحمّلت فعلاً من السيرفر
    expect(find.textContaining('الفواتير ·'), findsOneWidget);
  });

  testWidgets('لو صفحة اتزحزحت ورجّعت صف موجود، مفيش تكرار', (tester) async {
    var call = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: BillingCard(
            bill: bill,
            sub: sub,
            loadPage: (offset) async {
              call++;
              if (call == 1) {
                return (<Map<String, dynamic>>[for (var i = 0; i < 50; i++) _entry(i)], true);
              }
              return (<Map<String, dynamic>>[for (var i = 40; i < 99; i++) _entry(i)], false);
            },
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('شوف الكل'));
    await tester.pumpAndSettle();
    expect(find.textContaining('الفواتير · 99'), findsOneWidget);
  });

  testWidgets('من غير entries_total مفيش سطر ولا زرار (الشكل القديم)', (tester) async {
    final old = Map<String, dynamic>.from(bill)..remove('entries_total');
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: BillingCard(bill: old, sub: sub, loadPage: (o) async => (<Map<String, dynamic>>[], false)),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('شوف الكل'), findsNothing);
  });

  testWidgets('النافذة بتحمّل الصفحات لحد has_more=false وتعرض ١٣٣ كلهم', (tester) async {
    final calls = <int>[];
    // السيرفر بيقص entries_total على سقف الرد (١٠٠) والعدد الحقيقي في
    // entries_total_all — النافذة لازم تقرا الحقيقي.
    final big = Map<String, dynamic>.from(bill)
      ..['entries_total'] = 100
      ..['entries_total_all'] = 133;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: BillingCard(
            bill: big,
            sub: sub,
            loadPage: (offset) async {
              calls.add(offset);
              if (offset == 0) {
                return (<Map<String, dynamic>>[for (var i = 0; i < 100; i++) _entry(i)], true);
              }
              return (<Map<String, dynamic>>[for (var i = 100; i < 133; i++) _entry(i)], false);
            },
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('شوف الكل'));
    await tester.pumpAndSettle();

    // صفحتين: ١٠٠ وبعدها ٣٣ — والوقوف عند has_more=false
    expect(calls, [0, 100]);
    expect(find.text('الفواتير · 133'), findsOneWidget);
    expect(find.textContaining('مش كل الحركات'), findsNothing);
  });

  testWidgets('السيرفر وقف قبل الآخر: النافذة تقول معروض ١٠٠ من ١٣٣', (tester) async {
    final calls = <int>[];
    // السيرفر بيقص entries_total على سقف الرد (١٠٠) والعدد الحقيقي في
    // entries_total_all — النافذة لازم تقرا الحقيقي.
    final big = Map<String, dynamic>.from(bill)
      ..['entries_total'] = 100
      ..['entries_total_all'] = 133;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: BillingCard(
            bill: big,
            sub: sub,
            loadPage: (offset) async {
              calls.add(offset);
              if (offset == 0) {
                return (<Map<String, dynamic>>[for (var i = 0; i < 100; i++) _entry(i)], true);
              }
              // السيرفر بيقول «فيه كمان» بس مابيرجّعش صفوف (قص الرد عنده)
              return (<Map<String, dynamic>>[], true);
            },
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('شوف الكل'));
    await tester.pumpAndSettle();

    expect(calls, [0, 100]);
    expect(find.text('الفواتير · 100 من 133'), findsOneWidget);
    expect(find.textContaining('مش كل الحركات'), findsOneWidget);
  });

  testWidgets('بعد ما الـapi بقى يرجّع العدد الحقيقي: «معروض 30 من 133» من غير سطر الإجمالي',
      (tester) async {
    final fixed = Map<String, dynamic>.from(bill)
      ..['entries_total'] = 133
      ..['entries_total_all'] = 133
      ..['entries_has_more'] = true;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: BillingCard(
            bill: fixed,
            sub: sub,
            loadPage: (offset) async => (<Map<String, dynamic>>[], false),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('معروض 30 من 133'), findsOneWidget);
    expect(find.textContaining('الإجمالي'), findsNothing);
  });
}
