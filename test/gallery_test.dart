// لقطات كل شاشة على بيانات ثابتة بدون شبكة — دى لقطات «قبل/بعد» لإعادة
// التنظيم: بتتولّد قبل النقل وبعده وبتتقارن بالبكسل.
// الاستخدام: GALLERY=gallery_before flutter test test/gallery_test.dart --update-goldens
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:restaurant/core/constants/i18n.dart' as app;
import 'package:restaurant/core/di/locator.dart';
import 'package:restaurant/features/blocked_phones/domain/blocked_phone.dart';
import 'package:restaurant/core/network/api.dart';
import 'package:restaurant/core/theme/theme.dart';
import 'package:restaurant/features/blocked_phones/domain/blocked_phones_repo.dart';
import 'package:restaurant/features/hours/domain/hours_repo.dart';
import 'package:restaurant/features/items/domain/items_repo.dart';
import 'package:restaurant/features/orders/domain/orders_repo.dart';
import 'package:restaurant/features/settings/domain/settings_repo.dart';
import 'package:restaurant/features/activate/presentation/activate.dart';
import 'package:restaurant/features/blocked_phones/presentation/blocked_phones.dart';
import 'package:restaurant/features/home/presentation/home.dart';
import 'package:restaurant/features/hours/presentation/hours.dart';
import 'package:restaurant/features/items/presentation/items.dart';
import 'package:restaurant/features/orders/presentation/orders.dart';
import 'package:restaurant/features/settings/presentation/settings.dart';
import 'package:restaurant/features/splash/presentation/splash_gate.dart';

final String _out = Platform.environment['GALLERY'] ?? 'gallery_before';

Future<void> _loadFonts() async {
  final bytes = File('test/assets/NotoSansArabic.ttf').readAsBytesSync();
  // التطبيق بيستخدم عيلة 'sans'؛ بنسجّل نفس الخط بالاسمين عشان الثيم
  // الحقيقى يتصوّر بخط مقروء بدل مربعات Ahem.
  for (final family in ['Roboto', 'sans', 'TestArabic']) {
    final loader = FontLoader(family)
      ..addFont(Future<ByteData>.value(ByteData.view(bytes.buffer)));
    await loader.load();
  }
  final flutterRoot = Platform.environment['FLUTTER_ROOT'] ?? '/tmp/flutter';
  final icons = File(
          '$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf')
      .readAsBytesSync();
  final iconLoader = FontLoader('MaterialIcons')
    ..addFont(Future<ByteData>.value(ByteData.view(icons.buffer)));
  await iconLoader.load();
}

Map<String, dynamic> _order(String id, int n, String status, String name,
        String total,
        {String type = 'delivery',
        String pay = 'cash',
        String payStatus = 'unpaid'}) =>
    {
      'id': id,
      'order_number': n,
      'status': status,
      'order_type': type,
      'payment_method': pay,
      'payment_status': payStatus,
      'customer_name': name,
      'customer_phone': '01055512345',
      'items': [
        {'name': 'كشري كبير', 'quantity': 2, 'price': '45', 'total_price': '90'},
        {'name': 'بيبسي', 'quantity': 1, 'price': '12', 'total_price': '12'},
      ],
      'subtotal': '102',
      'service_fee': '3',
      'delivery_fee': '10',
      'total': total,
      'created_at': '2026-12-07T12:30:00Z',
      'address': 'شارع سعد زغلول 12، الإسكندرية',
      'notes': 'من غير شطة',
    };

final List<dynamic> _orders = [
  _order('o1', 101, 'new', 'أحمد محمود', '115'),
  _order('o2', 102, 'preparing', 'سارة إبراهيم', '115',
      type: 'pickup', pay: 'card', payStatus: 'paid'),
  _order('o3', 103, 'delivered', 'محمد فتحي', '115', payStatus: 'paid'),
];

final List<dynamic> _items = [
  {
    'id': 'i1',
    'name': 'كشري كبير',
    'price': '45',
    'category': 'الأطباق',
    'image_url': null,
    'is_available': true,
    'modifier_groups': [
      {
        'id': 'g1',
        'name': 'الإضافات',
        'options': [
          {'id': 'op1', 'name': 'جبنة زيادة', 'price': '5', 'is_active': true},
          {'id': 'op2', 'name': 'شطة', 'price': '0', 'is_active': false},
        ],
      },
    ],
  },
  {
    'id': 'i2',
    'name': 'بيبسي',
    'price': '12',
    'category': 'المشروبات',
    'image_url': null,
    'is_available': false,
    'modifier_groups': [],
  },
];

final Map<String, dynamic> _sub = {
  'plan_name': 'الباقة الشهرية',
  'status': 'active',
  'starts_at': '2026-12-01T00:00:00Z',
  'ends_at': '2026-12-31T00:00:00Z',
  'duration_days': 30,
  'days_left': 24,
};

final Map<String, dynamic> _bill = {
  'balance': -128.07,
  'month': '2026-12-01',
  'month_total': -128.07,
  'month_totals': {
    'commission': 42.5,
    'subscription_fee': 199.0,
    'payment_fee': 6.2,
    'settlement': -375.77,
  },
  'delivered_orders': 27,
  'subscription': {'orders_used': 27},
  'months': [
    {'month': '2026-12-01', 'total': -128.07},
    {'month': '2026-11-01', 'total': 250.0},
  ],
  'entries': [
    {
      'created_at': '2026-12-06T18:20:00Z',
      'kind': 'commission',
      'amount': 42.5,
    },
    {
      'created_at': '2026-12-05T11:05:00Z',
      'kind': 'settlement',
      'amount': -375.77,
    },
  ],
};

class FakeOrdersRepo implements OrdersRepo {
  @override
  Future<Map<String, dynamic>> orders({DateTime? since, String? sinceId}) async =>
      {'orders': _orders, 'server_time': '2026-12-07T12:00:00Z'};

  @override
  Future<Map<String, dynamic>> subscription() async => {'subscription': _sub};

  @override
  Future<void> collectCash(String id) async {}

  @override
  Future<void> setStatus(String id, String status,
      {String? reason, String? pickupCode}) async {}

  @override
  String? get token => null;
}

class FakeItemsRepo implements ItemsRepo {
  @override
  Future<List<dynamic>> items() async => _items;

  @override
  Future<void> setAvailable(dynamic id, bool value) async {}

  @override
  Future<void> setOptionActive(dynamic id, bool value) async {}
}

class EmptyItemsRepo implements ItemsRepo {
  @override
  Future<List<dynamic>> items() async => const [];

  @override
  Future<void> setAvailable(dynamic id, bool value) async {}

  @override
  Future<void> setOptionActive(dynamic id, bool value) async {}
}

class EmptyBlockedPhonesRepo implements BlockedPhonesRepo {
  @override
  Future<List<BlockedPhone>> list() async => const [];

  @override
  Future<void> remove(String id) async {}

  @override
  Future<String?> add(String phone) async => null;
}

class FakeHoursRepo implements HoursRepo {
  @override
  Future<List<dynamic>> hours() async => [
        {
          'day_of_week': 5,
          'is_closed': true,
          'opens_at': '10:00',
          'closes_at': '23:59'
        },
      ];

  @override
  Future<void> save(List<dynamic> hours) async {}
}

class FakeSettingsRepo implements SettingsRepo {
  @override
  Future<Map<String, dynamic>?> subscription() async => _sub;

  @override
  Future<Map<String, dynamic>> billing({int limit = 30, int offset = 0}) async => _bill;
}

class FakeBlockedPhonesRepo implements BlockedPhonesRepo {
  @override
  Future<List<BlockedPhone>> list() async => [
        BlockedPhone(id: 'b1', phone: '01055512345'),
        BlockedPhone(id: 'b2', phone: '01155598765'),
      ];

  @override
  Future<void> remove(String id) async {}

  @override
  Future<String?> add(String phone) async => 'new';
}

Widget _wrap(Widget child) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(fontFamily: 'TestArabic'),
      locale: const Locale('ar'),
      builder: (ctx, c) =>
          Directionality(textDirection: TextDirection.rtl, child: c!),
      home: child,
    );

Future<void> _shot(WidgetTester tester, Widget screen, String name,
    {Future<void> Function(WidgetTester)? settle}) async {
  tester.view.physicalSize = const Size(840, 1900);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(_wrap(screen));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 200));
  if (settle != null) await settle(tester);
  await expectLater(
      find.byType(MaterialApp), matchesGoldenFile('$_out/$name.png'));
  // قفل الشجرة عشان المؤقّتات تتلغي.
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await _loadFonts();
    app.T.lang = 'ar';
    app.langNotifier.value = 'ar';
    Api.token = null;
    setupLocator();
    getIt.unregister<OrdersRepo>();
    getIt.registerSingleton<OrdersRepo>(FakeOrdersRepo());
    getIt.unregister<ItemsRepo>();
    getIt.registerSingleton<ItemsRepo>(FakeItemsRepo());
    getIt.unregister<HoursRepo>();
    getIt.registerSingleton<HoursRepo>(FakeHoursRepo());
    getIt.unregister<SettingsRepo>();
    getIt.registerSingleton<SettingsRepo>(FakeSettingsRepo());
    getIt.unregister<BlockedPhonesRepo>();
    getIt.registerSingleton<BlockedPhonesRepo>(FakeBlockedPhonesRepo());
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    app.T.lang = 'ar';
    app.langNotifier.value = 'ar';
    // التخزين الآمن مش موجود فى الاختبارات: بنرد null بدل MissingPluginException.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
            (call) async => null);
  });

  testWidgets('splash', (t) async {
    await _shot(t, const SplashGate(child: SizedBox()), 'splash');
  });

  testWidgets('activate', (t) async {
    await _shot(t, const ActivateScreen(), 'activate');
  });

  testWidgets('home', (t) async {
    // dialog تنبيه الإشعارات بيظهر أول تشغيل بس: بنعلّم إنه اتقال قبل اللقطة.
    SharedPreferences.setMockInitialValues({'alerts_setup_prompted': true});
    await _shot(
        t,
        HomeScreen(restaurantName: 'مطعم النور', cachedOrders: _orders),
        'home');
  });

  testWidgets('orders', (t) async {
    await _shot(t, OrdersScreen(cachedOrders: _orders), 'orders');
  });

  testWidgets('items', (t) async {
    await _shot(t, const ItemsScreen(), 'items');
  });

  testWidgets('hours', (t) async {
    await _shot(t, const HoursScreen(), 'hours');
  });

  testWidgets('settings', (t) async {
    await _shot(t, const SettingsScreen(restaurantName: 'مطعم النور'),
        'settings');
  });

  testWidgets('blocked_phones', (t) async {
    await _shot(t, const BlockedPhonesScreen(), 'blocked_phones');
  });

  testWidgets('items_empty', (t) async {
    // حالة «مفيش أصناف»: بتغطى EmptyState المشترك.
    getIt.unregister<ItemsRepo>();
    getIt.registerSingleton<ItemsRepo>(EmptyItemsRepo());
    addTearDown(() {
      getIt.unregister<ItemsRepo>();
      getIt.registerSingleton<ItemsRepo>(FakeItemsRepo());
    });
    await _shot(t, const ItemsScreen(), 'items_empty');
  });

  testWidgets('blocked_empty', (t) async {
    // حالة «مفيش أرقام محظورة»: نفس الويدجت بنص بس.
    getIt.unregister<BlockedPhonesRepo>();
    getIt.registerSingleton<BlockedPhonesRepo>(EmptyBlockedPhonesRepo());
    addTearDown(() {
      getIt.unregister<BlockedPhonesRepo>();
      getIt.registerSingleton<BlockedPhonesRepo>(FakeBlockedPhonesRepo());
    });
    await _shot(t, const BlockedPhonesScreen(), 'blocked_empty');
  });

  testWidgets('order_sheet', (t) async {
    await _shot(
        t,
        Scaffold(
          body: OrderSheet(
              o: _orders.first,
              onAct: (id, a, {reason, pickupCode}) async {},
              onChanged: ({bool quiet = false}) async {}),
        ),
        'order_sheet');
  });
}
