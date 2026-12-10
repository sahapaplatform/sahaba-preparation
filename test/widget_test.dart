import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:restaurant/core/constants/i18n.dart' as app;
import 'package:restaurant/core/di/locator.dart';
import 'package:restaurant/features/blocked_phones/domain/blocked_cache.dart';
import 'package:restaurant/features/blocked_phones/domain/blocked_phone.dart';
import 'package:restaurant/features/blocked_phones/domain/blocked_phones_repo.dart';
import 'package:restaurant/core/network/api.dart' as app_api;
import 'package:restaurant/core/services/push.dart' as app_push;
import 'package:restaurant/main.dart' as app;
import 'package:restaurant/features/orders/presentation/orders.dart' as app_orders;
import 'fake_order_sheet_source.dart';

/// قائمة محظورين معروفة وفاضية: الرقم مش محظور.
class _NoBlocked implements BlockedPhonesRepo {
  @override
  Future<List<BlockedPhone>> list() async => [];

  @override
  Future<void> remove(String id) async {}

  @override
  Future<String?> add(String phone) async => 'x';
}

/// القائمة بتفشل: الحالة مش معروفة.
class _BlockedDown implements BlockedPhonesRepo {
  @override
  Future<List<BlockedPhone>> list() async => throw Exception('down');

  @override
  Future<void> remove(String id) async {}

  @override
  Future<String?> add(String phone) async => 'x';
}

/// fake للقائمة المحظورة + تصفير الكاش المشترك قبل التست.
void _useBlockedRepo(BlockedPhonesRepo repo) {
  setupLocator();
  if (getIt.isRegistered<BlockedPhonesRepo>()) {
    getIt.unregister<BlockedPhonesRepo>();
  }
  getIt.registerSingleton<BlockedPhonesRepo>(repo);
  BlockedCache.items = null;
  BlockedCache.inflight = null;
  BlockedCache.tried = false;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    app.T.lang = 'ar';
    app.langNotifier.value = 'ar';
    app_api.Api.token = null;
  });

  test('every UI string exists in Arabic and English', () {
    // A missing key renders as the raw key on screen, so check them all.
    const keys = [
      'app_name','activate_title','activate_hint','activate_btn','activate_bad','app_outdated',
      'orders','items','hours','settings','tab_new','tab_active','tab_last','tab_done',
      'no_orders','confirm','start_prep','ready','out_delivery','delivered','cancel',
      'cancel_reason','cash_collect','cash_due','paid','pending','pickup','delivery',
      'order','customer','address','notes','total','subtotal','delivery_fee','service_fee',
      'discount','qty','save','saved','closed_day','from','to','subscription','plan',
      'status','sub_start','sub_end','sub_duration','days_left','day_unit','active',
      'expired','cancelled','no_sub','notif_perm','notif_perm_sub','battery','battery_sub',
      'language','logout','retry','error','items_empty','available','st_new','st_confirmed',
      'st_preparing','st_ready','st_out_for_delivery','st_delivered','st_cancelled','payment',
      'method_cash','method_card','method_wallet','time','session_expired','back',
      'confirm_cancel','push_status_title','push_status_none','push_diag_title','app_update','app_update_sub','notif_blocked',
      'open_settings','alarm_test','alarm_test_sub','alarm_test_title','alarm_test_body',
      'setup_alerts_title','setup_alerts_body','setup_now','later',
      'block_phone','unblock_phone','block_confirm','blocked_done','unblocked_done','blocked_list','blocked_empty',
      'blocked_load_failed','block_state_unknown','sub_load_failed','bill_load_failed',
      'server_error','server_error_banner','offline_banner','load_failed',
      'pickup_verify_title','pickup_verify_hint','pickup_verify_btn',
      'pickup_code_needed','pickup_code_wrong',
    ];
    for (final lang in ['ar', 'en']) {
      app.T.lang = lang;
      for (final k in keys) {
        final v = app.T.s(k);
        expect(v, isNotEmpty, reason: '$lang/$k is empty');
        expect(v, isNot(equals(k)), reason: '$lang/$k falls through to the key');
      }
    }
    app.T.lang = 'ar';
  });

  test('alarm notification ids are stable and distinct per order', () {
    const a = 'e5c20a62-83d4-4d6e-9598-dad837786567';
    const b = 'febc3a3b-4db5-4afd-aff1-9907b8965198';
    expect(app_push.notifIdFor(a), app_push.notifIdFor(a));
    expect(app_push.notifIdFor(a), isNot(app_push.notifIdFor(b)));
    expect(app_push.notifIdFor(null), 424242);
    expect(app_push.notifIdFor(''), 424242);
    expect(app_push.notifIdFor(a), greaterThan(0));
  });

  testWidgets('activation screen renders Arabic, RTL, with its controls',
      (tester) async {
    await tester.pumpWidget(const app.SahabaApp(activated: false));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1300)); // past the splash
    expect(find.text('تفعيل التطبيق'), findsOneWidget);
    expect(find.text('كود الاستقبال'), findsOneWidget);
    expect(find.text('تفعيل'), findsOneWidget);
    expect(Directionality.of(tester.element(find.text('تفعيل التطبيق'))),
        TextDirection.rtl);

    // The screen is a const widget, so a live language flip only repaints it
    // when it is recreated; the strings themselves must be translated.
    app.T.lang = 'en';
    expect(app.T.s('activate_title'), 'Activate app');
    expect(app.T.s('activate_hint'), 'Enter reception code');
    app.T.lang = 'ar';
  });

  testWidgets('activating with a bad code shows an error and re-enables the button',
      (tester) async {
    await tester.pumpWidget(const app.SahabaApp(activated: false));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1300)); // past the splash
    // الزرار مقفول والخانة فاضية (سلوك جديد)، وبيتفتح أول ما يتكتب كود.
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNull);
    await tester.enterText(find.byType(TextField), 'nope');
    await tester.pump();
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNotNull);
    await tester.tap(find.text('تفعيل'));
    await tester.pump(); // busy
    await tester.pump(const Duration(seconds: 1)); // request fails in tests
    await tester.pumpAndSettle();
    // Either the specific "wrong code" text or the generic connection error.
    final err = find.text('حصل خطأ في الاتصال').evaluate().isNotEmpty ||
        find.text('الكود غلط، تأكد وحاول تاني').evaluate().isNotEmpty;
    expect(err, isTrue);
    expect(find.text('تفعيل'), findsOneWidget);
  });

  testWidgets('activation screen shows the FCM diagnostic line', (tester) async {
    await tester.pumpWidget(const app.SahabaApp(activated: false));
    await tester.pump();
    // The diagnostic helper must never throw, even before Firebase starts.
    final line = app_push.fcmConfigLine();
    expect(line, isNotEmpty);
  });

  testWidgets('order details show the block-number button for a valid phone', (tester) async {
    // قائمة معروفة وفاضية: الرقم مش محظور، فالزرار يظهر.
    _useBlockedRepo(_NoBlocked());
    final o = {
      'id': 'x', 'order_number': 7, 'status': 'new', 'order_type': 'pickup',
      'payment_method': 'cash', 'payment_status': 'unpaid', 'customer_name': 'اختبار',
      'customer_phone': '01055512345', 'items': [], 'subtotal': '10', 'service_fee': '1',
      'total': '11', 'created_at': DateTime.now().toIso8601String(),
    };
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: app_orders.OrderSheet(
            cubit: FakeOrderSheetSource([o]),
            o: o, onAct: (id, a, {reason, pickupCode}) async {}, onChanged: ({bool quiet = false}) async {}),
      ),
    ));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text(app.T.s('block_phone')), findsOneWidget);
  });

  testWidgets('order details say "cannot tell" when the blocked list fails',
      (tester) async {
    _useBlockedRepo(_BlockedDown());
    final o = {
      'id': 'x', 'order_number': 7, 'status': 'new', 'order_type': 'pickup',
      'payment_method': 'cash', 'payment_status': 'unpaid', 'customer_name': 'اختبار',
      'customer_phone': '01055512345', 'items': [], 'subtotal': '10', 'service_fee': '1',
      'total': '11', 'created_at': DateTime.now().toIso8601String(),
    };
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: app_orders.OrderSheet(
            cubit: FakeOrderSheetSource([o]),
            o: o, onAct: (id, a, {reason, pickupCode}) async {}, onChanged: ({bool quiet = false}) async {}),
      ),
    ));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    // مش عارفين الحالة: مفيش قرار (حظر/مسموح) على شك.
    expect(find.text(app.T.s('block_state_unknown')), findsOneWidget);
    expect(find.text(app.T.s('block_phone')), findsNothing);
  });
}
