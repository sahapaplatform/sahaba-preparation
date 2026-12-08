// أنواع الحركات في دفتر حساب المتجر: كل نوع بيرجّعه السيرفر لازم يظهر
// بالعربي في الشاشة، مش بكوده الخام (coupon_discount, ads_credit, ...).
// القائمة [billingKinds] هي نسخة الـCHECK constraint في sahaba-db.
import 'package:flutter_test/flutter_test.dart';

import 'package:restaurant/features/settings/presentation/billing_card.dart';

void main() {
  test('كل نوع حركة معروف له اسم عربي، مش كود خام', () {
    for (final k in billingKinds) {
      final ar = billingKindAr(k);
      expect(ar, isNot(k), reason: '$k لسه بيطلع بكوده الخام');
      expect(ar.trim(), isNotEmpty, reason: '$k طالع فاضي');
      expect(RegExp(r'[a-z_]').hasMatch(ar), isFalse,
          reason: '$k طالع فيه حروف إنجليزي: $ar');
    }
  });

  test('مفيش نوع متكرر في القائمة', () {
    expect(billingKinds.toSet().length, billingKinds.length);
  });

  test('الأنواع اللي كانت ناقصة ليها أسماء محددة', () {
    expect(billingKindAr('cancel_trip'), 'إلغاء توصيل');
    expect(billingKindAr('refund_food'), 'مرتجع أكل');
    expect(billingKindAr('cancel_penalty'), 'غرامة إلغاء');
    expect(billingKindAr('coupon_discount'), 'خصم كوبون');
    expect(billingKindAr('ads_credit'), 'رصيد إعلانات');
  });

  test('نوع مجهول بيطلع بكوده (مش بنخترع اسم)', () {
    expect(billingKindAr('some_future_kind'), 'some_future_kind');
  });
}
