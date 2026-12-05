import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' as intl;
import 'package:shared_preferences/shared_preferences.dart';

import '../api.dart';
import '../i18n.dart';
import '../push.dart';
import '../realtime.dart';
import '../theme.dart';
import 'blocked_phones.dart';

part 'order_card.dart';

// ===================== orders =====================

const statusKeys = [
  'new',
  'confirmed',
  'preparing',
  'ready',
  'out_for_delivery',
  'delivered',
  'cancelled'
];

String stLabel(String s) => T.s('st_$s');

class OrdersScreen extends StatefulWidget {
  final List<dynamic>? cachedOrders;
  const OrdersScreen({super.key, this.cachedOrders});
  @override
  State<OrdersScreen> createState() => OrdersScreenState();
}

class OrdersScreenState extends State<OrdersScreen>
    with WidgetsBindingObserver {
  late List<dynamic> orders;
  late bool loading;
  bool failed = false;
  bool offline = false;
  Timer? poll;
  int _polls = 0;
  String? _lastSync;
  StreamSubscription? sub;
  RealtimeFeed? rt;
  int statusTab = 0;
  // Plan usage for the free-trial banner: the API fills this in on every load.
  Map<String, dynamic>? planInfo;

  // Web only: ids of orders already known in 'new'. The first load primes the
  // set without ringing (they may be old); arrivals after that ring the alarm.
  final seenNew = <String>{};
  bool alarmPrimed = false;

  static const groups = [
    ['new'],
    ['confirmed', 'preparing'],
    ['ready', 'out_for_delivery'],
    ['delivered', 'cancelled'],
  ];

  @override
  void initState() {
    super.initState();
    // Cached orders paint in the first frame; the refresh replaces them.
    orders = widget.cachedOrders ?? [];
    loading = widget.cachedOrders == null;
    WidgetsBinding.instance.addObserver(this);
    load(quiet: widget.cachedOrders != null);
    // Quiet polls ask only for orders changed since the last sync, so an idle
    // restaurant downloads a few bytes instead of the whole list. Every 5th
    // poll (and every pull-to-refresh) does a full load as a safety net.
    // أندرويد: الطلب بيوصل لحظتها من الـFCM (orderEvents تحت)، فالدورة دى أمان بس كل دقيقتين.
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
        token: () => Api.token,
        prefKey: 'rt_refresh',
        onChange: () => load(quiet: true));
    rt!.start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    poll?.cancel();
    sub?.cancel();
    rt?.stop();
    super.dispose();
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

  Future<void> load({bool quiet = false, bool full = false}) async {
    _loadPlan();
    if (!quiet) setState(() {
      loading = true;
      failed = false;
    });
    try {
      final incremental = quiet && !full && _lastSync != null && orders.isNotEmpty;
      final since = incremental
          ? DateTime.tryParse(_lastSync!)?.subtract(const Duration(seconds: 15))
          : null;
      final j = await Api.call(
          'GET',
          since != null
              ? 'app/orders?limit=200&since=${Uri.encodeQueryComponent(since.toUtc().toIso8601String())}'
              : 'app/orders?limit=200');
      if (!mounted) return;
      final got = (j['orders'] as List?) ?? [];
      _lastSync = '${j['server_time'] ?? ''}'.isEmpty ? null : '${j['server_time']}';
      final changed = !incremental || got.isNotEmpty;
      setState(() {
        if (!incremental) {
          orders = got;
        } else if (got.isNotEmpty) {
          final byId = {for (final o in orders) '${o['id']}': o};
          for (final o in got) {
            byId['${o['id']}'] = o;
          }
          final merged = byId.values.toList()
            ..sort((a, b) => '${b['created_at']}'.compareTo('${a['created_at']}'));
          orders = merged.length > 300 ? merged.sublist(0, 300) : merged;
        }
        loading = false;
        failed = false;
        offline = false;
      });
      if (kIsWeb) _ringForNewArrivals();
      // Only rewrite the offline cache when something changed, and only the
      // newest 60 orders: a big list must not be re-serialised every poll.
      if (changed) {
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('orders_cache',
              jsonEncode(orders.length > 60 ? orders.sublist(0, 60) : orders));
        } catch (_) {}
      }
    } catch (_) {
      if (!mounted) return;
      // A failed background refresh keeps showing the last good list; only
      // the first load or an explicit refresh may blank the screen.
      if (quiet && orders.isNotEmpty) {
        if (!offline) setState(() => offline = true);
      }
      if (!quiet || orders.isEmpty) {
        setState(() {
          loading = false;
          failed = true;
        });
      }
    }
  }

  Future<void> act(String id, String action, {String? reason}) async {
    final i = orders.indexWhere((x) => x['id'] == id);
    Map<String, dynamic>? before;
    if (i >= 0) {
      before = Map<String, dynamic>.from(orders[i] as Map);
      setState(() {
        if (action == 'cash') {
          orders[i]['payment_status'] = 'paid';
        } else {
          orders[i]['status'] = action;
        }
      });
    }
    try {
      if (action == 'cash') {
        await Api.call('PATCH', 'app/orders/$id/cash-collected');
      } else {
        await Api.call('PATCH', 'app/orders/$id/status',
            body: {'status': action, if (reason != null) 'reason': reason});
      }
      unawaited(load(quiet: true));
    } catch (_) {
      if (i >= 0 && mounted) setState(() => orders[i] = before);
      rethrow;
    }
  }

  // Kept separate from the order list so a failed plan read never blocks orders.
  Future<void> _loadPlan() async {
    try {
      final j = await Api.call('GET', 'app/subscription');
      if (!mounted) return;
      setState(() => planInfo = j['subscription'] is Map
          ? Map<String, dynamic>.from(j['subscription'])
          : null);
    } catch (_) {}
  }

  Widget build(BuildContext context) {
    return Scaffold(
      appBar: brandedAppBar(T.s('orders')),
      // The pill bar sits under the app bar as a body header so it can be a
      // scrollable row of colored pills instead of cramped text tabs.
      body: Column(children: [
        if (offline)
          Container(
            width: double.infinity,
            color: const Color(0xFFFFF3E0),
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
            child: Text(T.s('offline_banner'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12.5, color: Color(0xFF8A5A00))),
          ),
        if (planInfo?['cap_reached'] == true)
          Container(
            width: double.infinity,
            color: const Color(0xFFFDECEC),
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
            child: Text(
                T.s('cap_banner')
                    .replaceAll('{n}', '${planInfo!['monthly_order_cap'] ?? ''}'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12.5, color: Color(0xFF9B1C1C))),
          ),
        _pillBar(),
        Expanded(child: _ordersBody()),
      ]),
    );
  }

  Widget _ordersBody() {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (failed) {
      return Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(T.s('load_failed')),
        TextButton(onPressed: load, child: Text(T.s('retry'))),
      ]));
    }
    // One page renders at a time with a quick fade. The old swipe view
    // composited two full pages every frame, which lagged hard on phone
    // browsers; this switches instantly.
    final g = groups[statusTab];
    final list = orders.where((o) => g.contains(o['status'])).toList();
    final Widget page = list.isEmpty
        ? ListView(children: [
            const SizedBox(height: 140),
            const Icon(Icons.receipt_long, size: 56, color: kLine),
            const SizedBox(height: 12),
            Center(
                child: Text(T.s('no_orders'),
                    style: const TextStyle(fontSize: 15, color: kMuted))),
          ])
        : ListView.builder(
            itemCount: list.length,
            itemBuilder: (ctx, i) =>
                OrderCard(o: list[i], onAct: act, onChanged: load),
          );
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 140),
      child: KeyedSubtree(
        key: ValueKey(statusTab),
        child: RefreshIndicator(onRefresh: load, child: page),
      ),
    );
  }

  // Colored status pills (scrollable so long labels never clip on phones),
  // each with a live count of its orders.
  Widget _pillBar() {
    const defs = [
      ('tab_new', 0xFFD97706),
      ('tab_active', 0xFF7C3AED),
      ('tab_last', 0xFF0E7490),
      ('tab_done', 0xFF4B5563),
    ];
    return SizedBox(
        height: 54,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
          itemCount: defs.length,
          itemBuilder: (_, i) {
            final (key, hex) = defs[i];
            final c = Color(hex);
            final sel = statusTab == i;
            final count =
                orders.where((o) => groups[i].contains(o['status'])).length;
            return Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: () => setState(() => statusTab = i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: sel ? c.withValues(alpha: .12) : Colors.white,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: sel ? c : kLine),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Container(
                        width: 8,
                        height: 8,
                        decoration:
                            BoxDecoration(color: c, shape: BoxShape.circle)),
                    const SizedBox(width: 7),
                    Text(T.s(key),
                        style: TextStyle(
                            fontSize: 13.5,
                            fontWeight:
                                sel ? FontWeight.w700 : FontWeight.w500,
                            color: sel ? c : kMuted)),
                    if (count > 0) ...[
                      const SizedBox(width: 7),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 1),
                        decoration: BoxDecoration(
                            color: sel ? c : kLine,
                            borderRadius: BorderRadius.circular(999)),
                        child: Text('$count',
                            style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: sel ? Colors.white : kMuted)),
                      ),
                    ],
                  ]),
                ),
              ),
            );
          },
        ),
      );
  }

  // Web-only new-order alarm: the first load primes the known set silently,
  // later arrivals ring (sound + browser notification) until the order opens.
  void _ringForNewArrivals() {
    final newIds = orders
        .where((o) => o['status'] == 'new')
        .map((o) => '${o['id']}')
        .toSet();
    if (!alarmPrimed) {
      alarmPrimed = true;
      seenNew.addAll(newIds);
      return;
    }
    for (final o in orders.where((o) => o['status'] == 'new')) {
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
}

String money(dynamic v) {
  final d = (v is num) ? v.toDouble() : double.tryParse('$v') ?? 0;
  return d == d.roundToDouble()
      ? '${d.toStringAsFixed(0)} ج'
      : '${d.toStringAsFixed(2)} ج';
}

String fmtTime(String? iso) {
  if (iso == null) return '';
  final dt = DateTime.tryParse(iso)?.toLocal();
  if (dt == null) return '';
  return intl.DateFormat('yyyy-MM-dd HH:mm').format(dt);
}

