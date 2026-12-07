// سكرين شوت لقسم «الفواتير» فى كارت الحسابات: بيانات وهمية بنفس شكل رد
// الـapi (months من الأحدث للأقدم ومفيهاش شهور فاضية + entries)، عشان
// نتأكد إن الشكل مقروء قبل ما ينشر.
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:restaurant/core/constants/i18n.dart' as app;
import 'package:restaurant/features/settings/presentation/billing_card.dart';

Future<void> _loadArabicFont() async {
  final bytes = File('test/assets/NotoSansArabic.ttf').readAsBytesSync();
  final loader = FontLoader('TestArabic')
    ..addFont(Future<ByteData>.value(ByteData.view(bytes.buffer)));
  await loader.load();
  final flutterRoot = Platform.environment['FLUTTER_ROOT'] ?? '/tmp/flutter';
  final icons = File('$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf')
      .readAsBytesSync();
  final iconLoader = FontLoader('MaterialIcons')
    ..addFont(Future<ByteData>.value(ByteData.view(icons.buffer)));
  await iconLoader.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await _loadArabicFont();
    app.T.lang = 'ar';
    app.langNotifier.value = 'ar';
  });

  testWidgets('invoices section', (tester) async {
    tester.view.physicalSize = const Size(1080, 2200);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    final bill = <String, dynamic>{
      'balance': -128.07,
      'month': '2026-12-01',
      'month_total': -128.07,
      'month_totals': {
        'commission': 42.5,
        'subscription_fee': 199.0,
        'payment_fee': 6.2,
        'settlement': -375.77,
      },
      'delivered_orders': 27,
      'subscription': {'orders_used': 27},
      'months': [
        {'month': '2026-12-01', 'total': -128.07},
        {'month': '2026-11-01', 'total': 250.0},
        {'month': '2026-09-01', 'total': -40.0},
      ],
      'entries': [
        {
          'created_at': '2026-12-06T18:20:00Z',
          'kind': 'commission',
          'amount': 42.5,
          'order_number': 326,
          'period_month': '2026-12-01'
        },
        {
          'created_at': '2026-12-03T11:00:00Z',
          'kind': 'settlement',
          'amount': -375.77,
          'order_number': null,
          'period_month': '2026-12-01'
        },
        {
          'created_at': '2026-12-01T09:00:00Z',
          'kind': 'subscription_fee',
          'amount': 199.0,
          'order_number': null,
          'period_month': '2026-12-01'
        },
      ],
    };
    final sub = <String, dynamic>{
      'billing_type': 'commission',
      'monthly_price': 199,
      'monthly_order_cap': 300,
    };

    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      builder: (ctx, c) => Directionality(textDirection: TextDirection.rtl, child: c!),
      theme: ThemeData(fontFamily: 'TestArabic', useMaterial3: true),
      home: Scaffold(
        backgroundColor: const Color(0xFFF6F7F9),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(12),
          child: BillingCard(bill: bill, sub: sub),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    // نفتح قسم الفواتير عشان الشهور والحركات تبان فى الصورة.
    await tester.tap(find.text(app.T.s('invoices')));
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(BillingCard),
      matchesGoldenFile('goldens/invoices.png'),
    );
  });
}
