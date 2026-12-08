// مرشّح الدورة التزايدية فى شاشة الطلبات.
//
// السيرفر بيرجّع مع كل دورة `next_since` + `next_id` (آخر صف فى الدفعة). التطبيق لازم يبعتهم
// زى ما هما للدورة اللى بعدها: صفحة ورا صفحة من غير ما صف يتكرر. ولو الـAPI قديم ومفيش
// `next_since`، بيرجع لسلوك `server_time − ١٥ ثانية` اللى كان شغال.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:restaurant/features/orders/domain/orders_repo.dart';
import 'package:restaurant/features/orders/state/orders_cubit.dart';

class _Repo implements OrdersRepo {
  _Repo(this.pages);

  final List<Map<String, dynamic>> pages;
  final calls = <Map<String, dynamic>>[];
  int _i = 0;

  @override
  Future<Map<String, dynamic>> orders({DateTime? since, String? sinceId}) async {
    calls.add({
      'since': since?.toUtc().toIso8601String(),
      'since_id': sinceId,
    });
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

Map<String, dynamic> _order(String id, String createdAt) => {
      'id': id,
      'status': 'new',
      'payment_method': 'cash',
      'payment_status': 'pending',
      'created_at': createdAt,
    };

void main() {
  // OrdersCubit بيسجّل WidgetsBindingObserver فى الباني، فالبايندنج لازم يبقى جاهز قبل أى test.
  TestWidgetsFlutterBinding.ensureInitialized();
  // OrdersCubit بيفتح التخزين الآمن (التوكن) جوه الباني، وبيعمل start للتحديثات الحية:
  // من غير mock للقناة الاختبار بيفشل بـMissingPluginException مش بسبب منطق المرشّح.
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
          const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
          (call) async => null);

  test('صفحتين ورا بعض بـnext_id: المرشّح بيتبعت زى ما هو ومفيش صف بيتكرر',
      () async {
    final repo = _Repo([
      // تحميل كامل: مفيش next_since/next_id
      {
        'orders': [
          _order('a', '2026-12-08T09:00:00Z'),
          _order('b', '2026-12-08T09:05:00Z'),
        ],
        'server_time': '2026-12-08T10:00:00.000Z',
      },
      // أول دورة تزايدية: السيرفر رجّع (ب) تانى مع (ج) ورجّع مرشّح مركّب
      {
        'orders': [
          _order('b', '2026-12-08T09:05:00Z'),
          _order('c', '2026-12-08T09:10:00Z'),
        ],
        'server_time': '2026-12-08T10:00:20.000Z',
        'next_since': '2026-12-08T10:00:20.000Z',
        'next_id': 'c',
      },
      // الدورة اللى بعدها: المرشّح (next_since, next_id) بلا أى طرح
      {
        'orders': [_order('d', '2026-12-08T09:15:00Z')],
        'server_time': '2026-12-08T10:00:40.000Z',
        'next_since': '2026-12-08T10:00:40.000Z',
        'next_id': 'd',
      },
    ]);
    final c = OrdersCubit(repo: repo);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await c.load(quiet: true);
    await c.load(quiet: true);

    // نداء ١: تحميل كامل
    expect(repo.calls[0]['since'], isNull);
    expect(repo.calls[0]['since_id'], isNull);
    // نداء ٢: مفيش next_id لسه → السلوك القديم (server_time − ١٥ ثانية)
    expect(repo.calls[1]['since'], '2026-12-08T09:59:45.000Z');
    expect(repo.calls[1]['since_id'], isNull);
    // نداء ٣: المرشّح المركّب زى ما السيرفر رجّعه
    expect(repo.calls[2]['since'], '2026-12-08T10:00:20.000Z');
    expect(repo.calls[2]['since_id'], 'c');

    final ids = [for (final o in c.state.orders) '${(o as Map)['id']}'];
    expect(ids.length, ids.toSet().length, reason: 'مفيش صف متكرر');
    expect(ids.toSet(), {'a', 'b', 'c', 'd'});
    await c.close();
  });

  test('API قديم من غير next_since: بيفضل على server_time − ١٥ ثانية', () async {
    final repo = _Repo([
      {
        'orders': [_order('a', '2026-12-08T09:00:00Z')],
        'server_time': '2026-12-08T10:00:00.000Z',
      },
      {
        'orders': [_order('b', '2026-12-08T09:05:00Z')],
        'server_time': '2026-12-08T10:00:20.000Z',
      },
      {
        'orders': <dynamic>[],
        'server_time': '2026-12-08T10:00:40.000Z',
      },
    ]);
    final c = OrdersCubit(repo: repo);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await c.load(quiet: true);
    await c.load(quiet: true);

    expect(repo.calls[1]['since'], '2026-12-08T09:59:45.000Z');
    expect(repo.calls[1]['since_id'], isNull);
    expect(repo.calls[2]['since'], '2026-12-08T10:00:05.000Z');
    expect(repo.calls[2]['since_id'], isNull);
    await c.close();
  });
}
