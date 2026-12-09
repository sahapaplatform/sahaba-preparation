// حارس على كارت الحسابات: مجموع المكوّنات المعروضة لازم يساوي إجمالي الشهر.
// العيب (صف نوشن 2026-12-09، المتجر #11 على اللايف): المعروض 251.69 مقابل رصيد
// 241.57، والفرق 10.12 = refund_food 90.12 + ads_credit −80 — مكوّنين كانوا
// بيتحسبوا في الرصيد ومش بيتعرضوا خالص (الكارت كان بيعرض ٦ أنواع بس).
import 'package:flutter_test/flutter_test.dart';

import 'package:restaurant/features/settings/presentation/billing_card.dart';

void main() {
  test('مكونات المتجر #11 تجمع على إجمالي الشهر بالظبط', () {
    // أرقام month_totals من اللايف بعد استبعاد غرامة الإلغاء التجريبية.
    const totals = <String, dynamic>{
      'adjustment': 57.6,
      'ads_credit': -80,
      'commission': 208.78,
      'food_credit': -356.5,
      'payment_fee': 12.43,
      'refund_food': 90.12,
      'delivery_fee': 0,
      'coupon_discount': 0,
      'platform_discount': -174,
    };
    final rows = billingComponentRows(totals);
    final sum = rows.fold<num>(0, (a, e) => a + e.value);
    expect(sum, closeTo(-241.57, 0.005));
    final byLabel = {for (final r in rows) r.key: r.value};
    expect(byLabel['مرتجع أكل'], 90.12);
    expect(byLabel['رصيد إعلانات'], -80);
  });

  test('نوع جديد مش في billingKinds مابيختفيش من المجموع', () {
    final rows = billingComponentRows({'commission': 10, 'brand_new_kind': 5});
    expect(rows.fold<num>(0, (a, e) => a + e.value), 15);
    expect(rows.any((r) => r.value == 5 && r.key != 'عمولة'), isTrue);
  });
}
