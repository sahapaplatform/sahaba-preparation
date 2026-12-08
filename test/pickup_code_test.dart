// كود استلام العميل: ٤ أرقام قبل «تم التسليم» في طلب الاستلام بس.
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:restaurant/core/constants/i18n.dart';
import 'package:restaurant/core/network/api_error.dart';
import 'package:restaurant/features/order_sheet/presentation/order_sheet_actions.dart';
import 'package:restaurant/features/order_sheet/presentation/pickup_verify_dialog.dart';
import 'package:restaurant/features/orders/domain/orders_repo.dart';
import 'package:restaurant/features/orders/state/orders_cubit.dart';

class _Repo implements OrdersRepo {
  final calls = <Map<String, dynamic>>[];

  @override
  Future<Map<String, dynamic>> orders({DateTime? since, String? sinceId}) async =>
      {'orders': <dynamic>[]};

  @override
  Future<Map<String, dynamic>> subscription() async => {'subscription': null};

  @override
  Future<void> collectCash(String id) async {}

  @override
  Future<void> setStatus(String id, String status,
      {String? reason, String? pickupCode}) async {
    calls.add({
      'id': id,
      'status': status,
      'reason': reason,
      'pickup_code': pickupCode
    });
  }

  @override
  String? get token => null;
}

typedef Act = Future<void> Function(String id, String action,
    {String? reason, String? pickupCode});

Future<void> _openDialog(WidgetTester tester, Act onAct) async {
  await tester.pumpWidget(MaterialApp(
      home: Builder(
          builder: (ctx) => Scaffold(
              body: Center(
                  child: TextButton(
                      onPressed: () => showDialog<bool>(
                          context: ctx,
                          builder: (_) =>
                              PickupVerifyDialog(orderId: 'o1', onAct: onAct)),
                      child: const Text('open')))))));
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
            (call) async => null);
  });

  setUp(() => T.lang = 'ar');
  tearDown(() => T.lang = 'ar');

  testWidgets('كود غلط: رسالة واضحة، والخانة بتفضل مفتوحة والزرار شغال',
      (tester) async {
    final sent = <String?>[];
    await _openDialog(tester, (id, action, {reason, pickupCode}) async {
      sent.add(pickupCode);
      throw ApiError('PICKUP_CODE_INVALID', status: 409);
    });
    await tester.enterText(find.byType(TextField), '1111');
    await tester.tap(find.text(T.s('pickup_verify_btn')));
    await tester.pumpAndSettle();

    expect(find.text(T.s('pickup_code_wrong')), findsOneWidget);
    expect(find.byType(PickupVerifyDialog), findsOneWidget);
    expect(sent, ['1111']);
    final btn = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(btn.onPressed, isNotNull);
  });

  testWidgets('كود ناقص: مفيش نداء للسيرفر', (tester) async {
    var called = 0;
    await _openDialog(tester, (id, action, {reason, pickupCode}) async {
      called++;
    });
    await tester.enterText(find.byType(TextField), '12');
    await tester.tap(find.text(T.s('pickup_verify_btn')));
    await tester.pumpAndSettle();
    expect(find.text(T.s('pickup_code_needed')), findsOneWidget);
    expect(called, 0);
  });

  testWidgets('كود صح: بيتبعت مع التسليم والخانة بتقفل', (tester) async {
    final sent = <Map<String, String?>>[];
    await _openDialog(tester, (id, action, {reason, pickupCode}) async {
      sent.add({'id': id, 'action': action, 'code': pickupCode});
    });
    await tester.enterText(find.byType(TextField), '4821');
    await tester.tap(find.text(T.s('pickup_verify_btn')));
    await tester.pumpAndSettle();

    expect(sent, [
      {'id': 'o1', 'action': 'delivered', 'code': '4821'}
    ]);
    expect(find.byType(PickupVerifyDialog), findsNothing);
  });

  test('الكيوبت بيوصّل الكود للريبو', () async {
    final repo = _Repo();
    final c = OrdersCubit(repo: repo);
    await Future<void>.delayed(Duration.zero);
    await c.act('o1', 'delivered', pickupCode: '4821');
    expect(repo.calls.last['status'], 'delivered');
    expect(repo.calls.last['pickup_code'], '4821');
    await c.close();
  });

  testWidgets('زرار «تم التسليم» في طلب استلام بيفتح خانة الكود مش يبعت',
      (tester) async {
    final next = <String>[];
    var pickup = 0;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: OrderSheetActions(
      o: {'status': 'ready', 'order_type': 'pickup'},
      cancelling: false,
      reason: TextEditingController(),
      onNext: next.add,
      onPickupDeliver: () => pickup++,
      onConfirmCancel: () async {},
      onStartCancel: () {},
      onCancelBack: () {},
    ))));
    await tester.tap(find.text(T.s('delivered')));
    expect(pickup, 1);
    expect(next, isEmpty);
  });

  testWidgets('طلب التوصيل مالوش علاقة بالكود', (tester) async {
    final next = <String>[];
    var pickup = 0;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: OrderSheetActions(
      o: {'status': 'ready', 'order_type': 'delivery'},
      cancelling: false,
      reason: TextEditingController(),
      onNext: next.add,
      onPickupDeliver: () => pickup++,
      onConfirmCancel: () async {},
      onStartCancel: () {},
      onCancelBack: () {},
    ))));
    await tester.tap(find.text(T.s('out_delivery')));
    expect(next, ['out_for_delivery']);
    expect(pickup, 0);
  });
}
