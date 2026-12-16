// صف 8196: عدّاد التاب من السيرفر بيعدّ الجدول كله، والقايمة نافذة.
//
// العيب اللى اتشاف حى: «جديد ٨» والقايمة فاضية، و«قيد التنفيذ ١٦» وكارت واحد —
// لأن التحميل الكامل كان بيجيب أحدث ٢٠٠ صف بـcreated_at desc، وأوردر قديم لسه
// مفتوح بيخرج منها. الحل: السيرفر بيرجّع كل الحيّة + أحدث المنتهية، والتطبيق
// مايقصّش الحيّة لما يدمج (كان بيقصّ على ٣٠٠ بـcreated_at).
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:restaurant/features/orders/domain/orders_repo.dart';
import 'package:restaurant/features/orders/state/orders_cubit.dart';

class _Repo implements OrdersRepo {
  _Repo(this.pages);

  final List<Map<String, dynamic>> pages;
  int _i = 0;

  @override
  Future<Map<String, dynamic>> orders({DateTime? since, String? sinceId}) async {
    final page = _i < pages.length
        ? pages[_i]
        : <String, dynamic>{'orders': <dynamic>[]};
    _i++;
    return page;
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

Map<String, dynamic> _order(String id, String status, String createdAt) => {
      'id': id,
      'status': status,
      'payment_method': 'cash',
      'payment_status': 'pending',
      'created_at': createdAt,
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
          const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
          (call) async => null);

  test('الدمج مايقصّش الطلبات الحيّة: أوردر قديم لسه مفتوح بيفضل فى القايمة',
      () async {
    final full = <dynamic>[
      for (var i = 0; i < 305; i++)
        _order('d$i', 'delivered',
            '2026-12-15T10:${(i % 60).toString().padLeft(2, '0')}:00Z'),
      _order('new-1', 'new', '2026-11-01T08:00:00Z'),
      _order('prep-1', 'preparing', '2026-11-02T08:00:00Z'),
    ];
    final repo = _Repo([
      {'orders': full, 'server_time': '2026-12-16T00:00:00.000Z'},
      {
        'orders': [_order('d999', 'delivered', '2026-12-16T01:00:00Z')],
        'server_time': '2026-12-16T01:00:20.000Z',
        'next_since': '2026-12-16T01:00:20.000Z',
        'next_id': 'd999',
      },
    ]);
    final c = OrdersCubit(repo: repo);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await c.load(quiet: true);

    final ids = [for (final o in c.state.orders) '${(o as Map)['id']}'];
    expect(ids, contains('new-1'), reason: 'الطلب الجديد القديم لازم يفضل');
    expect(ids, contains('prep-1'), reason: 'طلب قيد التحضير لازم يفضل');
    final delivered = c.state.orders
        .where((o) => '${(o as Map)['status']}' == 'delivered')
        .length;
    expect(delivered, lessThanOrEqualTo(300),
        reason: 'السقف على المنتهية بس، مش على الحيّة');
    await c.close();
  });
}
