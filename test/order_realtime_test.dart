// الأوردر الملغي لازم يختفى من قائمة الاستقبال (مش يفضل معروض بحالة تانية).
// السيرفر بيرجّع أوردر الكاش الملغي عادى (شرط القائمة:
// payment_status = 'paid' or payment_method = 'cash')، والكارت غير المدفوع
// الملغي بيختفى من الرد خالص — فالفلاتر هنا هى اللى بتشيله من الشاشة،
// والحدث اللحظى بيشيله قبل ما الجلب الجديد يوصل.
import 'package:flutter_test/flutter_test.dart';

import 'package:restaurant/features/orders/state/orders_cubit.dart';

void main() {
  Map<String, dynamic> order(String id, String method, {String status = 'new'}) => {
        'id': id,
        'status': status,
        'payment_status': method == 'cash' ? 'pending' : 'paid',
        'payment_method': method,
      };

  test('أوردر كارت اتلغى: الصف بيتشال من القائمة', () {
    final out = applyOrderEvent(
        [order('a', 'card'), order('b', 'cash')],
        {'order_id': 'a', 'status': 'cancelled'});
    expect(out.length, 1);
    expect((out.single as Map)['id'], 'b');
  });

  test('أوردر كارت استرداد معلّق: بيتشال برضه', () {
    final out =
        applyOrderEvent([order('a', 'card')], {'order_id': 'a', 'status': 'refund_pending'});
    expect(out, isEmpty);
  });

  test('أوردر كاش اتلغى: بيتشال زى الكارت (ميفضلش فى القائمة)', () {
    final out = applyOrderEvent(
        [order('a', 'card'), order('b', 'cash')],
        {'order_id': 'b', 'status': 'cancelled'});
    expect(out.length, 1);
    expect((out.single as Map)['id'], 'a');
  });

  test('حدث لحالة عادية مبيغيّرش القائمة', () {
    final before = [order('a', 'card')];
    final out = applyOrderEvent(before, {'order_id': 'a', 'status': 'preparing'});
    expect(identical(out, before), isTrue);
  });

  test('حدث من غير بيانات آمن', () {
    final before = [order('a', 'card')];
    expect(identical(applyOrderEvent(before, null), before), isTrue);
    expect(identical(applyOrderEvent(before, {'status': 'cancelled'}), before),
        isTrue);
  });

  test('رد السيرفر: الأوردرات الملغية بتتشال من القايمة', () {
    final rows = [
      order('a', 'cash'),
      order('b', 'cash', status: 'cancelled'),
      order('c', 'card', status: 'refunded'),
      order('d', 'card', status: 'preparing'),
      order('e', 'card', status: 'refund_pending'),
    ];
    final out = liveOrders(rows);
    expect(out.map((o) => (o as Map)['id']), ['a', 'd']);
  });

  test('الكاش القديم: الملغي بيتشال منه كمان', () {
    final cached = [order('a', 'cash'), order('b', 'cash', status: 'cancelled')];
    expect(liveOrders(cached).length, 1);
  });

  test('isGoneOrder بتعرف الحالات التلاتة وبس', () {
    for (final st in ['cancelled', 'refund_pending', 'refunded']) {
      expect(isGoneOrder({'status': st}), isTrue, reason: st);
    }
    for (final st in ['new', 'confirmed', 'preparing', 'ready',
      'out_for_delivery', 'delivered']) {
      expect(isGoneOrder({'status': st}), isFalse, reason: st);
    }
    expect(isGoneOrder(null), isFalse);
  });
}
