// صف 8196 (تكملة): تاب «منتهي» كان بيوقف عند ١٢ كارت والعدّاد ٣٣٤.
//
// السبب: التحميل الكامل بيرجّع أحدث نافذة من المنتهية بس، ومفيش طريقة تطلب
// الأقدم — الفوتر بيوعد بحاجة مش بتحصل. الحل: زرار «تحميل المزيد» بيمشي على
// مرشّح الـAPI (next_since/next_id) صفحة ورا صفحة، والعدّاد مايتغيّرش.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:restaurant/features/orders/domain/orders_repo.dart';
import 'package:restaurant/features/orders/state/orders_cubit.dart';

class _PagingRepo implements OrdersRepo {
  _PagingRepo({this.closed = 300, this.pageSize = 100});

  final int closed;
  final int pageSize;
  int _cursor = 0;
  final calls = <Map<String, String?>>[];

  Map<String, dynamic> _order(String id) => {
        'id': id,
        'status': 'delivered',
        'payment_method': 'cash',
        'payment_status': 'pending',
        'created_at': '2026-12-15T10:00:00Z',
      };

  @override
  Future<Map<String, dynamic>> orders({DateTime? since, String? sinceId}) async {
    calls.add({'since': since?.toIso8601String(), 'sinceId': sinceId});
    final counts = {'delivered': closed, 'cancelled': 288};
    if (since == null) {
      // التحميل الكامل: نافذة الأحدث بس — ١٢ كارت من ٣٠٠.
      return {
        'orders': [
          for (var i = 0; i < 12 && i < closed; i++) _order('p$i'),
        ],
        'counts': counts,
        'server_time': '2026-12-16T00:00:00.000Z',
      };
    }
    final start = _cursor;
    final end = start + pageSize > closed ? closed : start + pageSize;
    final rows = [for (var i = start; i < end; i++) _order('p$i')];
    _cursor = end;
    return {
      'orders': rows,
      'counts': counts,
      'next_since': '2026-11-01T10:00:00.${_cursor.toString().padLeft(3, '0')}Z',
      'next_id': 'cur-$_cursor',
    };
  }

  @override
  Future<Map<String, dynamic>> subscription() async => {'subscription': null};

  @override
  Future<void> collectCash(String id) async {}

  @override
  Future<void> setStatus(String id, String status,
      {String? reason, String? pickupCode}) async {}

  @override
  String? get token => null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
          const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
          (call) async => null);

  test('تاب «منتهي» بيحمّل الصفحات كلها بالتدريج والعدّاد مايتغيّرش', () async {
    final repo = _PagingRepo(closed: 300, pageSize: 100);
    final c = OrdersCubit(repo: repo);
    await Future<void>.delayed(const Duration(milliseconds: 30));

    int delivered() => c.state.orders
        .where((o) => '${(o as Map)['status']}' == 'delivered')
        .length;

    expect(delivered(), 12, reason: 'التحميل الكامل بيجيب نافذة الأحدث بس');
    expect(c.state.counts['delivered'], 300);
    expect(c.state.closedDone, isFalse);

    var guard = 0;
    while (!c.state.closedDone && guard++ < 10) {
      await c.loadMoreFinished();
    }

    expect(c.state.closedDone, isTrue, reason: 'الباجينيشن بيخلص');
    expect(delivered(), 300, reason: 'كل المنتهية اتحمّلت بالتدريج');
    expect(c.state.counts['delivered'], 300,
        reason: 'العدّاد من السيرفر مايتغيّرش بالباجينيشن');

    // مرشّح الباجينيشن منفصل عن مرشّح الـpoll: بعد ما حمّلنا الصفحات، الـpoll
    // لسه بيروح بمرشّحه هو (server_time − ١٥ ثانية) مش بمرشّح الباجينيشن.
    repo.calls.clear();
    await c.load(quiet: true);
    expect(repo.calls.single['since'], '2026-12-15T23:59:45.000Z');
    expect(repo.calls.single['sinceId'], isNull,
        reason: 'مرشّح الباجينيشن مابيتسرّبش للـpoll');
    await c.close();
  });
}
