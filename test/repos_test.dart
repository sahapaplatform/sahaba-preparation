// اختبارات الـRepos: الكيوبتات بتشتغل على fake من غير أى شبكة، والـlocator
// بيرجّع التنفيذ الحقيقى اللى فوق Api.
import 'package:flutter_test/flutter_test.dart';

import 'package:restaurant/core/constants/i18n.dart';
import 'package:restaurant/core/di/locator.dart';
import 'package:restaurant/features/blocked_phones/domain/blocked_phone.dart';
import 'package:restaurant/features/activate/domain/activate_repo.dart';
import 'package:restaurant/features/activate/state/activate_cubit.dart';
import 'package:restaurant/features/blocked_phones/domain/blocked_phones_repo.dart';
import 'package:restaurant/features/hours/domain/hours_repo.dart';
import 'package:restaurant/features/items/domain/items_repo.dart';
import 'package:restaurant/features/orders/domain/orders_repo.dart';
import 'package:restaurant/features/settings/domain/settings_repo.dart';
import 'package:restaurant/features/blocked_phones/state/blocked_phones_cubit.dart';
import 'package:restaurant/features/blocked_phones/state/block_phone_cubit.dart';
import 'package:restaurant/features/blocked_phones/domain/blocked_cache.dart';
import 'package:restaurant/features/hours/state/hours_cubit.dart';
import 'package:restaurant/features/items/state/items_cubit.dart';
import 'package:restaurant/features/settings/state/settings_cubit.dart';
import 'package:restaurant/core/network/api_error.dart';

class FakeActivateRepo implements ActivateRepo {
  @override
  Future<Map<String, dynamic>> activate(String code) async =>
      {'token': 't', 'restaurant': {'name': 'مطعم', 'slug': 's'}};
}

class FakeItemsRepo implements ItemsRepo {
  FakeItemsRepo(this._items);

  final List<dynamic> _items;
  final calls = <String>[];

  @override
  Future<List<dynamic>> items() async => _items;

  @override
  Future<void> setAvailable(dynamic id, bool value) async =>
      calls.add('$id=$value');

  @override
  Future<void> setOptionActive(dynamic id, bool value) async =>
      calls.add('opt:$id=$value');
}

class FakeHoursRepo implements HoursRepo {
  FakeHoursRepo(this._list);

  final List<dynamic> _list;
  List<dynamic>? saved;

  @override
  Future<List<dynamic>> hours() async => _list;

  @override
  Future<void> save(List<dynamic> hours) async => saved = hours;
}

class FakeBlockedPhonesRepo implements BlockedPhonesRepo {
  FakeBlockedPhonesRepo(this.items);

  List<BlockedPhone> items;
  final removed = <String>[];

  @override
  Future<List<BlockedPhone>> list() async => items;

  @override
  Future<void> remove(String id) async {
    removed.add(id);
    items = items.where((e) => e.id != id).toList();
  }

  @override
  Future<String?> add(String phone) async {
    items = [...items, BlockedPhone(id: 'new', phone: phone)];
    return 'new';
  }
}

class FakeSettingsRepo implements SettingsRepo {
  @override
  Future<Map<String, dynamic>?> subscription() async => {'id': 's1'};

  @override
  Future<Map<String, dynamic>> billing({int limit = 30, int offset = 0}) async => {'total_due': 10};
}

/// بيرجع null من غير أى فشل: الحالة الوحيدة اللى معناها «مفيش اشتراك».
class EmptySettingsRepo implements SettingsRepo {
  @override
  Future<Map<String, dynamic>?> subscription() async => null;

  @override
  Future<Map<String, dynamic>> billing({int limit = 30, int offset = 0}) async => {'total_due': 0};
}

/// بيرمى الخطأ المطلوب من نداء الاشتراك.
class FailingSettingsRepo implements SettingsRepo {
  FailingSettingsRepo(this.error);

  final Object error;

  @override
  Future<Map<String, dynamic>?> subscription() async => throw error;

  @override
  Future<Map<String, dynamic>> billing({int limit = 30, int offset = 0}) async => throw error;
}

/// بيفشل أول مرة بس، عشان يتأكد إن «حاول تانى» بيرجع يحمّل.
class FlakySettingsRepo implements SettingsRepo {
  bool failed = false;

  @override
  Future<Map<String, dynamic>?> subscription() async {
    if (!failed) {
      failed = true;
      throw ApiError('SERVER');
    }
    return {'id': 's1'};
  }

  @override
  Future<Map<String, dynamic>> billing({int limit = 30, int offset = 0}) async => {'total_due': 0};
}

/// الاشتراك بيرجع تمام، ونداء الحسابات بيفشل أول مرة بس.
class BillFailingSettingsRepo implements SettingsRepo {
  bool failed = false;

  @override
  Future<Map<String, dynamic>?> subscription() async => {'id': 's1'};

  @override
  Future<Map<String, dynamic>> billing({int limit = 30, int offset = 0}) async {
    if (!failed) {
      failed = true;
      throw ApiError('SERVER');
    }
    return {'total_due': 5};
  }
}

/// الأرقام المحظورة: القائمة بتفشل دايماً.
class FailingBlockedRepo implements BlockedPhonesRepo {
  FailingBlockedRepo(this.error);

  final Object error;

  @override
  Future<List<BlockedPhone>> list() async => throw error;

  @override
  Future<void> remove(String id) async => throw error;

  @override
  Future<String?> add(String phone) async => throw error;
}

/// القائمة بتفشل أول مرة بس، وبعدين بترجع رقم واحد.
class FlakyBlockedRepo implements BlockedPhonesRepo {
  bool failed = false;

  @override
  Future<List<BlockedPhone>> list() async {
    if (!failed) {
      failed = true;
      throw ApiError('SERVER');
    }
    return [BlockedPhone(id: 'b1', phone: '0100')];
  }

  @override
  Future<void> remove(String id) async {}

  @override
  Future<String?> add(String phone) async => 'new';
}

void main() {
  test('الـlocator بيرجّع التنفيذ الحقيقى اللى فوق Api', () {
    setupLocator();
    expect(itemsRepo(), isA<ApiItemsRepo>());
    expect(ordersRepo(), isA<ApiOrdersRepo>());
    expect(hoursRepo(), isA<ApiHoursRepo>());
    expect(settingsRepo(), isA<ApiSettingsRepo>());
    expect(blockedPhonesRepo(), isA<ApiBlockedPhonesRepo>());
    expect(activateRepo(), isA<ApiActivateRepo>());
  });

  test('ActivateCubit بيفتح الزرار من الحالة من غير setState', () async {
    final c = ActivateCubit(repo: FakeActivateRepo());
    expect(c.state.canSubmit, isFalse);
    c.setCode('  ');
    expect(c.state.canSubmit, isFalse);
    c.setCode('1234');
    expect(c.state.canSubmit, isTrue);
    expect(c.state, isA<ActivateIdle>());
    await c.close();
  });

  test('ItemsCubit بيحمّل الأصناف من الـrepo ويقلّب التوفر', () async {
    final repo = FakeItemsRepo([
      {'id': 'i1', 'is_available': true}
    ]);
    final c = ItemsCubit(repo: repo);
    await pumpEventQueue();
    expect(c.state.items.length, 1);
    expect(c.state.loading, isFalse);
    await c.toggle(c.state.items.first, false);
    expect(repo.calls, ['i1=false']);
    await c.close();
  });

  test('HoursCubit بيقرا ويحفظ المواعيد عن طريق الـrepo', () async {
    final repo = FakeHoursRepo([
      {
        'day_of_week': 0,
        'is_closed': true,
        'opens_at': '09:00',
        'closes_at': '17:00'
      }
    ]);
    final c = HoursCubit(repo: repo);
    await pumpEventQueue();
    expect(c.state.hours[0]['is_closed'], isTrue);
    expect(c.state.hours[1]['opens_at'], '10:00');
    await c.save();
    expect(repo.saved, isNotNull);
    await c.close();
  });

  test('BlockedPhonesCubit بيفك الحظر عن طريق الـrepo', () async {
    final repo = FakeBlockedPhonesRepo([BlockedPhone(id: 'b1', phone: '0100')]);
    final c = BlockedPhonesCubit(repo: repo);
    await pumpEventQueue();
    expect(c.state.items!.length, 1);
    await c.unblock(c.state.items!.first);
    await pumpEventQueue();
    expect(repo.removed, ['b1']);
    expect(c.state.items, isEmpty);
    await c.close();
  });

  test('SettingsCubit بيقرا الاشتراك والفاتورة من الـrepo', () async {
    final c = SettingsCubit(repo: FakeSettingsRepo());
    await pumpEventQueue();
    expect(c.state.sub?['id'], 's1');
    expect(c.state.bill?['total_due'], 10);
    expect(c.state.loading, isFalse);
    await c.close();
  });

  test('اشتراك null من رد ناجح = «مفيش اشتراك»، مش فشل', () async {
    final c = SettingsCubit(repo: EmptySettingsRepo());
    await pumpEventQueue();
    expect(c.state.sub, isNull);
    expect(c.state.subFailed, isFalse);
    expect(c.state.subHidden, isFalse);
    expect(c.state.subError, isNull);
    expect(c.state.loading, isFalse);
    await c.close();
  });

  test('فشل نداء الاشتراك = subFailed + رسالة، مش «مفيش اشتراك»', () async {
    final c = SettingsCubit(repo: FailingSettingsRepo(ApiError('SERVER')));
    await pumpEventQueue();
    expect(c.state.subFailed, isTrue);
    expect(c.state.subHidden, isFalse);
    expect(c.state.subError, T.s('sub_load_failed'));
    expect(c.state.loading, isFalse);
    await c.close();
  });

  test('STORE_SUBSCRIPTION_HIDDEN يخفى الكارت مش يقول «مفيش اشتراك»', () async {
    final c = SettingsCubit(
        repo: FailingSettingsRepo(ApiError('STORE_SUBSCRIPTION_HIDDEN')));
    await pumpEventQueue();
    expect(c.state.subHidden, isTrue);
    expect(c.state.subFailed, isFalse);
    expect(c.state.subError, isNull);
    await c.close();
  });

  test('«حاول تانى» بيرجع يحمّل الاشتراك بعد الفشل', () async {
    final c = SettingsCubit(repo: FlakySettingsRepo());
    await pumpEventQueue();
    expect(c.state.subFailed, isTrue);
    await c.retry();
    await pumpEventQueue();
    expect(c.state.subFailed, isFalse);
    expect(c.state.sub?['id'], 's1');
    await c.close();
  });

  test('فشل نداء الحسابات = billFailed + رسالة، مش كارت مختفى', () async {
    final c = SettingsCubit(repo: BillFailingSettingsRepo());
    await pumpEventQueue();
    expect(c.state.billFailed, isTrue);
    expect(c.state.billError, T.s('bill_load_failed'));
    expect(c.state.sub?['id'], 's1');
    await c.close();
  });

  test('«حاول تاني» لكارت الحسابات بيرجّعه', () async {
    final c = SettingsCubit(repo: BillFailingSettingsRepo());
    await pumpEventQueue();
    expect(c.state.billFailed, isTrue);
    await c.retryBilling();
    await pumpEventQueue();
    expect(c.state.billFailed, isFalse);
    expect(c.state.bill?['total_due'], 5);
    await c.close();
  });

  test('فشل تحميل الأرقام المحظورة ≠ «مفيش أرقام محظورة»', () async {
    final c = BlockedPhonesCubit(repo: FailingBlockedRepo(ApiError('SERVER')));
    await pumpEventQueue();
    expect(c.state.failed, isTrue);
    // مش قائمة فاضية: فاضية معناها «النداء رجع ومفيش أرقام».
    expect(c.state.items, isNull);
    await c.close();
  });

  test('«حاول تاني» فى الأرقام المحظورة بيرجع يحمّل', () async {
    final c = BlockedPhonesCubit(repo: FlakyBlockedRepo());
    await pumpEventQueue();
    expect(c.state.failed, isTrue);
    await c.retry();
    await pumpEventQueue();
    expect(c.state.failed, isFalse);
    expect(c.state.items, isNotEmpty);
    await c.close();
  });

  test('صف حظر الرقم: لو القائمة فشلت بيقول «مش عارف» مش «مسموح»', () async {
    BlockedCache.items = null;
    BlockedCache.inflight = null;
    BlockedCache.tried = false;
    final c = BlockPhoneCubit(
        phone: '0100', repo: FailingBlockedRepo(ApiError('SERVER')));
    await pumpEventQueue();
    expect(c.state.unknown, isTrue);
    expect(c.state.blockedId, isNull);
    await c.close();
  });

  test('صف حظر الرقم: «حاول تاني» بيرجع يحدد الحالة', () async {
    BlockedCache.items = null;
    BlockedCache.inflight = null;
    BlockedCache.tried = false;
    final c = BlockPhoneCubit(phone: '0100', repo: FlakyBlockedRepo());
    await pumpEventQueue();
    expect(c.state.unknown, isTrue);
    await c.retry();
    await pumpEventQueue();
    expect(c.state.unknown, isFalse);
    expect(c.state.blockedId, 'b1');
    await c.close();
  });
}
