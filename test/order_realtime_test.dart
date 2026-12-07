// حدث الـrealtime لازم يشيل الأوردر الملغي من قائمة الاستقبال على طول:
// الأوردر الكارت اللي بيتلغى وبيتعمل له استرداد بيختفى من رد السيرفر خالص
// (شرط القائمة: payment_status = 'paid' or payment_method = 'cash')، فلو
// استنينا الجلب بس الصف القديم بيفضل معروض كأنه «جديد · مدفوع».
import 'package:flutter_test/flutter_test.dart';

import 'package:restaurant/features/orders/state/orders_cubit.dart';

void main() {
  Map<String, dynamic> order(String id, String method) => {
        'id': id,
        'status': 'new',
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

  test('أوردر كاش اتلغى: بيتقفل على حالته وميفضلش «جديد»', () {
    final out = applyOrderEvent(
        [order('a', 'card'), order('b', 'cash')],
        {'order_id': 'b', 'status': 'cancelled'});
    expect(out.length, 2);
    expect((out[1] as Map)['status'], 'cancelled');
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
}
