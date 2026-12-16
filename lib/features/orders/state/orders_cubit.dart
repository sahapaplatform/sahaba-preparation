import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/di/locator.dart';
import '../../../core/network/api_error.dart';
import '../domain/orders_repo.dart';
import '../../order_sheet/state/order_sheet_source.dart';
import '../../../core/constants/i18n.dart';
import '../../../core/services/push.dart';
import '../../../core/services/realtime.dart';
import '../../../core/services/secure_store.dart';

// ===================== orders =====================
// كل حالة شاشة الطلبات هنا: القائمة، التحميل، الفشل، الأوفلاين، التاب المفتوح
// وبانر الباقة. الودجت بترسم الحالة بس؛ الكيوبت هو اللى بيسأل السيرفر،
// بيستقبل التحديث اللحظى، وبيدوّر الـpoll.

/// مفتاح «مفيش قيمة» فى copyWith عشان نقدر نرجّع planInfo لـnull.
const Object _unset = Object();

/// حالات معناها إن الأوردر خرج من شغل المطبخ: ملغي، أو مسترد/استرداد معلّق.
/// الأوردر اللى فيها بيتشال من قائمة الاستقبال خالص (مش بس من التاب الحيّة).
///
/// ليه الفلترة هنا مش على السيرفر: الـAPI بيرجّع
/// (payment_status = 'paid' or payment_method = 'cash')، فالكارت غير المدفوع
/// الملغي بيختفى من الرد أصلًا، لكن أوردر الكاش الملغي بيرجع عادى — ولو
/// سبناه المطعم بيفضل شايفه ويحضّره. وطلب أحمد صريح: الملغي يتشال من القائمة.
const goneOrderStatuses = {'cancelled', 'refund_pending', 'refunded'};

/// الأوردر ده خارج شغل المطبخ؟
bool isGoneOrder(dynamic o) =>
    o is Map && goneOrderStatuses.contains('${o['status']}');

/// بتشيل الأوردرات الملغية من أى قايمة جايه من السيرفر أو من الكاش.
List<dynamic> liveOrders(Iterable<dynamic> rows) =>
    [for (final o in rows) if (!isGoneOrder(o)) o];

/// الأوردر لسه شغل مفتوح (مش منتهى ولا ملغى)؟
///
/// السقوف (٢٠٠ من السيرفر / ٣٠٠ عند الدمج) المفروض تمسّ الصفوف المنتهية بس:
/// أوردر قديم لسه `new` أو `preparing` لازم يفضل فى القايمة مهما كان عمره،
/// وإلا التاب يفضل شايل عدّاد من السيرفر وقايمته فاضية (صف 8196).
bool isOpenOrder(dynamic o) =>
    o is Map && !isGoneOrder(o) && '${o['status']}' != 'delivered';

/// بتطبّق حدث realtime واحد على القائمة: الأوردر اللى خرج من شغل المطبخ
/// بيتشال فورًا (كاش أو كارت)، وأى حدث تانى بيرجّع القائمة زى ما هي —
/// إعادة الجلب الكاملة اللى بعدها هى اللى بتصلّح الباقى.
List<dynamic> applyOrderEvent(List<dynamic> orders, Map<String, dynamic>? rec) {
  final st = rec?['status'];
  final id = '${rec?['order_id'] ?? rec?['id'] ?? ''}';
  if (st is! String || id.isEmpty || !goneOrderStatuses.contains(st)) {
    return orders;
  }
  final i = orders.indexWhere((o) => '${(o as Map)['id']}' == id);
  if (i < 0) return orders;
  return List<dynamic>.from(orders)..removeAt(i);
}

/// سجل الطلبات اللى خرجت من القائمة لأن حالتها بقت ملغي/مسترد.
///
/// القائمة بتشيل الملغي، فالشيت المفتوح بيشوف الطلب اختفى. الاختفاء لوحده مش
/// كفاية: الطلب ممكن يخرج برضه من نافذة التحميل (٢٠٠/٣٠٠) أو من فلتر تاب تانى.
/// السجل ده هو اللى بيفرّق بين «العميل لغى» و«الطلب خرج من الشاشة»، والتصرف
/// فى الحالتين مختلف: الأولى تقفل الشيت، والتانية تعرضه للقراءة بس.
class GoneOrders {
  final _status = <String, String>{};

  /// بيتسجل لما السيرفر يقول إن الحالة بقت ملغي/مسترد.
  void mark(String id, String? status) {
    if (id.isEmpty) return;
    if (status != null && goneOrderStatuses.contains(status)) {
      _status[id] = status;
    }
  }

  /// الطلب رجع فى القائمة بحالة أحدث — السجل بيتمسح عشان مايفضلش حابس الشيت.
  void keep(Iterable<String> ids) {
    for (final id in ids) {
      _status.remove(id);
    }
  }

  bool isGone(String id) => _status.containsKey(id);

  String? statusOf(String id) => _status[id];

  void clear() => _status.clear();
}

/// عدد تاب من عدّادات السيرفر: مجموع حالات المجموعة (صف 81a4).
/// التاب الرابع فيه 'delivered' و'cancelled' مع بعض، فالمجموع هو اللي بيتعرض.
int tabCount(Map<String, int> counts, List<String> group) =>
    group.fold<int>(0, (a, s) => a + (counts[s] ?? 0));

class OrdersState {
  const OrdersState({
    this.orders = const [],
    this.loading = true,
    this.failed = false,
    this.failure,
    this.statusTab = 0,
    this.planInfo,
    this.counts = const {},
    this.loadingMore = false,
    this.closedDone = false,
    this.closedCap = 300,
  });

  final List<dynamic> orders;
  final bool loading;
  final bool failed;
  /// سبب آخر فشل: شبكة ولا سيرفر. البانر بيقول السبب الحقيقي مش «مفيش نت» دايمًا.
  final ApiFailure? failure;
  final int statusTab;

  /// بيانات الباقة للبانر (بتملاها الـAPI مع كل تحميل).
  final Map<String, dynamic>? planInfo;

  /// عدّادات التابات من السيرفر (status → عدد) — صف 81a4. القايمة المحمّلة
  /// مسقوفة (٢٠٠ كاملة / ٣٠٠ بعد الدمج)، فأوردر قديم لسه «جديد» بيخرج من
  /// النافذة لما طلبات جديدة توصل، والعدّاد يفضل ثابت. السيرفر بيعدّ من
  /// الجدول مباشرة. فاضي = نسخة API قديمة، والشاشة بترجع للعدّ المحلي.
  final Map<String, int> counts;

  /// بتحمّل صفحة أقدم من الطلبات المنتهية دلوقتي؟
  final bool loadingMore;

  /// خلصت كل صفحات المنتهية (مفيش أقدم من كده)؟
  final bool closedDone;

  /// سقف صفوف المنتهية المحفوظة بعد الدمج. بيكبر مع كل صفحة المستخدم بيطلبها،
  /// عشان الدورة التزايدية ماترميش الصفحات القديمة اللى حمّلها بنفسه.
  final int closedCap;

  // الحالة هنا مش Equatable عن قصد: القائمة ممكن توصل ٣٠٠ طلب، ومقارنة قيمة
  // على كل emit أغلى من إعادة الرسم نفسها. كل emit بيرسم زى setState بالظبط.
  OrdersState copyWith({
    List<dynamic>? orders,
    bool? loading,
    bool? failed,
    Object? failure = _unset,
    int? statusTab,
    Object? planInfo = _unset,
    Map<String, int>? counts,
    bool? loadingMore,
    bool? closedDone,
    int? closedCap,
  }) =>
      OrdersState(
        orders: orders ?? this.orders,
        loading: loading ?? this.loading,
        failed: failed ?? this.failed,
        failure: identical(failure, _unset) ? this.failure : failure as ApiFailure?,
        statusTab: statusTab ?? this.statusTab,
        planInfo: identical(planInfo, _unset)
            ? this.planInfo
            : planInfo as Map<String, dynamic>?,
        counts: counts ?? this.counts,
        loadingMore: loadingMore ?? this.loadingMore,
        closedDone: closedDone ?? this.closedDone,
        closedCap: closedCap ?? this.closedCap,
      );
}

class OrdersCubit extends Cubit<OrdersState>
    with WidgetsBindingObserver
    implements OrderSheetSource {
  OrdersCubit({List<dynamic>? cachedOrders, OrdersRepo? repo})
      : _repo = repo ?? ordersRepo(),
        super(OrdersState(
          // آخر طلبات محفوظة بترسم من أول فريم؛ التحديث بيلحقها.
          // الكاش ممكن يكون من نسخة قديمة فيها أوردرات ملغية — بتتشال هنا.
          orders: liveOrders(cachedOrders ?? const []),
          loading: cachedOrders == null,
        )) {
    WidgetsBinding.instance.addObserver(this);
    load(quiet: cachedOrders != null);
    // Quiet polls ask only for orders changed since the last sync, so an idle
    // restaurant downloads a few bytes instead of the whole list. Every 5th
    // poll (and every pull-to-refresh) does a full load as a safety net.
    // أندرويد: الطلب بيوصل لحظتها من الـFCM (orderEvents)، فالدورة دى أمان بس كل دقيقتين.
    // الويب: مفيش push خالص، فبيفضل ٢٠ ثانية زى ما هو.
    poll = Timer.periodic(Duration(seconds: kIsWeb ? 20 : 120), (_) {
      _polls++;
      load(quiet: true, full: _polls % 5 == 0);
    });
    sub = orderEvents.stream.listen((_) => load(quiet: true));
    // تحديث لحظى من السيرفر: أى تغيير فى طلبات المتجر ده بس (RLS على order_events).
    // لو فشل أى جزء منه، السؤال البطيقى (١٢٠ ثانية على أندرويد) شغال زى ما هو.
    rt = RealtimeFeed(
        path: 'app/realtime',
        token: () => _repo.token,
        prefKey: 'rt_refresh',
        onChange: _onRealtime);
    rt!.start();
  }

  final OrdersRepo _repo;
  Timer? poll;
  Timer? _reloadTimer;
  StreamSubscription? sub;
  RealtimeFeed? rt;
  int _polls = 0;
  String? _lastSync;
  // آخر صف اتسلّم من الدورة التزايدية — بيكمّل المرشّح مع _lastSync
  String? _lastSyncId;

  // باجينيشن المنتهية: مرشّح مستقل تمامًا عن مرشّح الـpoll فوق.
  String? _pageSince;
  String? _pageId;
  bool _pageBusy = false;
  bool _pageDone = false;

  // Web only: ids of orders already known in 'new'. The first load primes the
  // set without ringing (they may be old); arrivals after that ring the alarm.
  final seenNew = <String>{};
  bool alarmPrimed = false;

  /// الطلبات اللى خرجت من القائمة لأن العميل/المتجر لغاها — الشيت بيسأل هنا.
  final gone = GoneOrders();

  /// الطلب خرج من القائمة لأن حالته بقت ملغي/مسترد؟ (مش لأنه خرج من التاب)
  @override
  bool isGone(String id) => gone.isGone(id);

  void selectTab(int i) {
    if (i == state.statusTab) return;
    emit(state.copyWith(statusTab: i));
  }

  Future<void> load({bool quiet = false, bool full = false}) async {
    _loadPlan();
    if (!quiet) {
      emit(state.copyWith(loading: true, failed: false));
    }
    try {
      final incremental =
          quiet && !full && _lastSync != null && state.orders.isNotEmpty;
      final cursor = incremental ? DateTime.tryParse(_lastSync!) : null;
      // المرشّح (next_since, next_id) هو آخر صف اتسلّم بالظبط، فمفيش طرح ١٥ ثانية هنا:
      // الطرح بيأخّر المرشّح ويعيد صفوف اتسلّمت خلاص. لو الـAPI رجّع server_time بس
      // (نسخة قديمة)، بنرجع لسلوك «server_time − ١٥ ثانية» اللى كان شغال.
      final since = incremental
          ? (_lastSyncId != null
              ? cursor
              : cursor?.subtract(const Duration(seconds: 15)))
          : null;
      final j = await _repo.orders(
          since: since, sinceId: incremental ? _lastSyncId : null);
      if (isClosed) return;
      // عدّادات التابات: السيرفر بيبعتها مع كل رد (صف 81a4). لو الرد من نسخة
      // API قديمة مفيش counts، فبنسيب اللي عندنا والشاشة بتعدّ محليًا.
      final countsRaw = j['counts'];
      final counts = countsRaw is Map
          ? {
              for (final e in countsRaw.entries)
                '${e.key}': e.value is num ? (e.value as num).toInt() : 0
            }
          : null;
      final raw = (j['orders'] as List?) ?? const [];
      // الملغي بيتشال من الرد نفسه، والـids بتاعته بنستخدمها عشان نمسح صفوف
      // قديمة معلّقة عندنا (دمج الـsince مبيمسحش اللى السيرفر بطّل يرجّعه).
      final got = liveOrders(raw);
      // الملغي بيتشال من القائمة وبيتسجل فى السجل فى نفس الوقت: الشيت المفتوح
      // بيسأل السجل ده عشان يعرف إن السبب إلغاء مش خروج من نافذة التحميل.
      final goneNow = <String, String>{};
      for (final o in raw) {
        if (isGoneOrder(o) && o is Map) {
          goneNow['${o['id']}'] = '${o['status']}';
        }
      }
      final goneIds = goneNow.keys.toSet();
      gone.keep([for (final o in got) if (o is Map) '${o['id']}']);
      goneNow.forEach(gone.mark);
      // المرشّح للدورة الجاية: next_since/next_id لو موجودين، وإلا server_time (نسخة قديمة).
      final nextSince = '${j['next_since'] ?? j['server_time'] ?? ''}';
      _lastSync = nextSince.isEmpty ? null : nextSince;
      final nextId = '${j['next_id'] ?? ''}';
      _lastSyncId = nextId.isEmpty ? null : nextId;
      final changed = !incremental || got.isNotEmpty || goneIds.isNotEmpty;
      var orders = state.orders;
      if (!incremental) {
        // التحميل الكامل بيجيب نافذة الأحدث بس. الصفحات الأقدم اللى المستخدم
        // حمّلها بنفسه بتفضل (المنتهية مش بتتغيّر)، وإلا كل خامس poll كان
        // بيرجّعه لنافذة ٢٠٠ ويضيّع اللى حمّله.
        final gotIds = {for (final o in got) '${(o as Map)['id']}'};
        final kept = [
          for (final o in state.orders)
            if (o is Map && !gotIds.contains('${o['id']}') && !isOpenOrder(o)) o
        ];
        orders = [...got, ...kept]
          ..sort((a, b) => '${b['created_at']}'.compareTo('${a['created_at']}'));
      } else if (got.isNotEmpty || goneIds.isNotEmpty) {
        final byId = {for (final o in orders) '${(o as Map)['id']}': o};
        for (final id in goneIds) {
          byId.remove(id);
        }
        for (final o in got) {
          byId['${(o as Map)['id']}'] = o;
        }
        final merged = byId.values.toList()
          ..sort((a, b) => '${b['created_at']}'.compareTo('${a['created_at']}'));
        // السقف على الصفوف المنتهية بس (صف 8196): الطلبات الحيّة كلها بتفضل،
        // وإلا أوردر قديم لسه 'new' يختفى من القايمة والعدّاد يفضل شايله.
        final open = [for (final o in merged) if (isOpenOrder(o)) o];
        final closed = [for (final o in merged) if (!isOpenOrder(o)) o];
        orders = [
          ...open,
          ...(closed.length > state.closedCap
              ? closed.sublist(0, state.closedCap)
              : closed)
        ];
      }
      emit(state.copyWith(
          orders: orders,
          loading: false,
          failed: false,
          failure: null,
          counts: counts ?? state.counts));
      if (kIsWeb) _ringForNewArrivals();
      // Only rewrite the offline cache when something changed, and only the
      // newest 60 orders: a big list must not be re-serialised every poll.
      if (changed) {
        try {
          await SecureStore.writeCache(
              jsonEncode(orders.length > 60 ? orders.sublist(0, 60) : orders));
        } catch (_) {}
      }
    } catch (e) {
      if (isClosed) return;
      final f = ApiFailure.from(e);
      // A failed background refresh keeps showing the last good list; only
      // the first load or an explicit refresh may blank the screen.
      if (quiet && state.orders.isNotEmpty) {
        if (state.failure != f) emit(state.copyWith(failure: f));
      }
      if (!quiet || state.orders.isEmpty) {
        emit(state.copyWith(loading: false, failed: true, failure: f));
      }
    }
  }

  /// بيجيب صفحة أقدم من الطلبات المنتهية (زرار «تحميل المزيد»).
  ///
  /// التحميل الكامل بيرجّع أحدث `limit` منتهية بس، فتاب «منتهي» كان بيوقف عند
  /// اللى اتحمّل (١٢ كارت من ٣٣٤). هنا بنمشى على مرشّح الـAPI نفسه
  /// (`next_since` + `next_id`) من أقدم وقت، صفحة ورا صفحة.
  ///
  /// المرشّح ده **منفصل** عن مرشّح الـpoll (`_lastSync`/`_lastSyncId`): الـpoll
  /// بيسأل «إيه اللى اتغيّر من آخر مرة»، والباجينيشن بيسأل «هات اللى قبل كده».
  /// لو اتشاركوا، أول صفحة باجينيشن كانت هتزحزح مرشّح الـpoll فتضيّع تحديثات،
  /// وأول poll كان هيحرّك مرشّح الباجينيشن فيرجّع نفس الصفحة.
  Future<void> loadMoreFinished() async {
    if (_pageBusy || _pageDone) return;
    _pageBusy = true;
    emit(state.copyWith(loadingMore: true));
    try {
      // أول صفحة من أقدم وقت ممكن: المرشّح المركّب (ms, id) بيرجّع من الأول.
      final since = _pageSince == null
          ? DateTime.utc(1970)
          : (DateTime.tryParse(_pageSince!) ?? DateTime.utc(1970));
      final j = await _repo.orders(since: since, sinceId: _pageId);
      if (isClosed) return;
      final raw = (j['orders'] as List?) ?? const [];
      final got = liveOrders(raw);
      final nextSince = '${j['next_since'] ?? ''}';
      final nextId = '${j['next_id'] ?? ''}';
      // مفيش تقدّم (نفس المرشّح رجع) أو صفحة فاضية = مفيش أقدم من كده.
      final advanced = nextSince.isNotEmpty &&
          (nextSince != _pageSince || nextId != (_pageId ?? ''));
      final byId = {for (final o in state.orders) '${(o as Map)['id']}': o};
      for (final o in got) {
        byId['${(o as Map)['id']}'] = o;
      }
      final merged = byId.values.toList()
        ..sort((a, b) => '${b['created_at']}'.compareTo('${a['created_at']}'));
      final open = [for (final o in merged) if (isOpenOrder(o)) o];
      final closed = [for (final o in merged) if (!isOpenOrder(o)) o];
      if (raw.isEmpty || !advanced) {
        _pageDone = true;
      } else {
        _pageSince = nextSince;
        _pageId = nextId.isEmpty ? null : nextId;
      }
      emit(state.copyWith(
          orders: [...open, ...closed],
          loadingMore: false,
          closedDone: _pageDone,
          closedCap: closed.length > state.closedCap
              ? closed.length
              : state.closedCap));
    } catch (e) {
      if (isClosed) return;
      emit(state.copyWith(loadingMore: false, failure: ApiFailure.from(e)));
    } finally {
      _pageBusy = false;
    }
  }

  Future<void> act(String id, String action,
      {String? reason, String? pickupCode}) async {
    final i = state.orders.indexWhere((x) => x['id'] == id);
    Map<String, dynamic>? before;
    if (i >= 0) {
      before = Map<String, dynamic>.from(state.orders[i] as Map);
      // القائمة بتتحدث على طول (optimistic)، فالشيت يقفل فورًا.
      final optimistic = Map<String, dynamic>.from(before);
      if (action == 'cash') {
        optimistic['payment_status'] = 'paid';
      } else {
        optimistic['status'] = action;
      }
      final list = List<dynamic>.from(state.orders);
      list[i] = optimistic;
      emit(state.copyWith(orders: list));
    }
    try {
      if (action == 'cash') {
        await _repo.collectCash(id);
      } else {
        await _repo.setStatus(id, action,
            reason: reason, pickupCode: pickupCode);
      }
      unawaited(load(quiet: true));
    } catch (_) {
      if (i >= 0 && !isClosed) {
        final list = List<dynamic>.from(state.orders);
        list[i] = before!;
        emit(state.copyWith(orders: list));
      }
      rethrow;
    }
  }

  // حدث realtime: المقفول يتشال/يتقفل فورًا، وبعدها إعادة جلب كاملة بعد
  // debounce قصير — الجلب الكامل بيستبدل القائمة كلها (orders = got) فمفيش
  // صفوف قديمة بتفضل معلّقة. الجلب هنا quiet، فالشاشة مابتعملش spinner
  // ومابترفّش: emit واحد بالقائمة الجديدة.
  void _onRealtime(Map<String, dynamic>? rec) {
    final next = applyOrderEvent(state.orders, rec);
    if (!identical(next, state.orders)) {
      if (next.length < state.orders.length) {
        final goneId = '${rec?['order_id'] ?? rec?['id'] ?? ''}';
        gone.mark(goneId, '${rec?['status']}');
        seenNew.remove(goneId);
        unawaited(stopOrderAlarmFor(goneId));
      }
      if (!isClosed) emit(state.copyWith(orders: next));
    }
    _reloadTimer?.cancel();
    _reloadTimer = Timer(const Duration(milliseconds: 1200), () {
      if (!isClosed) load(quiet: true, full: true);
    });
  }

  // Kept separate from the order list so a failed plan read never blocks orders.
  Future<void> _loadPlan() async {
    try {
      final sub = await _repo.subscription();
      if (isClosed) return;
      emit(state.copyWith(planInfo: sub));
    } catch (_) {}
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Returning to the app (icon or tray) always refreshes, so an order that
    // arrived while backgrounded shows at once instead of waiting for a poll.
    if (state == AppLifecycleState.resumed) {
      rt?.wake();
      load(quiet: true, full: true);
    }
  }

  // Web-only new-order alarm: the first load primes the known set silently,
  // later arrivals ring (sound + browser notification) until the order opens.
  void _ringForNewArrivals() {
    final newIds = state.orders
        .where((o) => o['status'] == 'new')
        .map((o) => '${o['id']}')
        .toSet();
    if (!alarmPrimed) {
      alarmPrimed = true;
      seenNew.addAll(newIds);
      return;
    }
    for (final o in state.orders.where((o) => o['status'] == 'new')) {
      final id = '${o['id']}';
      if (seenNew.add(id)) {
        unawaited(ringOrderAlarm(
            T.s('new_order_title'), '${T.s('order')} #${o['order_number'] ?? ''}',
            id: notifIdFor(id), payload: id));
      }
    }
    for (final id in seenNew.difference(newIds)) {
      unawaited(stopOrderAlarmFor(id));
    }
    seenNew.retainAll(newIds);
  }

  @override
  Future<void> close() {
    WidgetsBinding.instance.removeObserver(this);
    poll?.cancel();
    _reloadTimer?.cancel();
    sub?.cancel();
    rt?.stop();
    return super.close();
  }
}
