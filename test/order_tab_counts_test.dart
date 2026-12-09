import 'package:flutter_test/flutter_test.dart';
import 'package:restaurant/features/orders/state/orders_cubit.dart';

/// صف 81a4: عدّادات تابات الطلبات بتيجي من السيرفر. التطبيق كان بيعدّها من آخر
/// ٢٠٠ صف محمّل، فأوردر قديم لسه «جديد» كان بيخرج من النافذة لما طلبات جديدة
/// توصل — العدّاد يفضل ثابت (٩ قبل و٩ بعد وصول طلبين) والطلب يختفي من القايمة.
void main() {
  const newGroup = ['new'];
  const activeGroup = ['confirmed', 'preparing'];
  const lastGroup = ['ready', 'out_for_delivery'];
  const doneGroup = ['delivered', 'cancelled'];

  test('التاب الرابع بيجمع delivered وcancelled', () {
    expect(tabCount({'delivered': 30, 'cancelled': 4}, doneGroup), 34);
  });

  test('التاب التاني بيجمع confirmed وpreparing', () {
    expect(tabCount({'confirmed': 3, 'preparing': 12}, activeGroup), 15);
  });

  test('حالة مش في المجموعة مش بتتحسب', () {
    expect(tabCount({'new': 9, 'preparing': 5}, newGroup), 9);
    expect(tabCount({'new': 9}, lastGroup), 0);
  });

  test('عدّاد فاضي = صفر مش خطأ', () {
    expect(tabCount(const {}, newGroup), 0);
  });
}
