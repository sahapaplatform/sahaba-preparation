import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' as intl;
import 'package:shared_preferences/shared_preferences.dart';

import '../api.dart';
import '../i18n.dart';
import '../push.dart';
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
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late TabController tabs;
  late List<dynamic> orders;
  late bool loading;
  bool failed = false;
  Timer? poll;
  StreamSubscription? sub;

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
    tabs = TabController(length: 4, vsync: this);
    // Cached orders paint in the first frame; the refresh replaces them.
    orders = widget.cachedOrders ?? [];
    loading = widget.cachedOrders == null;
    WidgetsBinding.instance.addObserver(this);
    load(quiet: widget.cachedOrders != null);
    poll = Timer.periodic(const Duration(seconds: 20), (_) => load(quiet: true));
    sub = orderEvents.stream.listen((_) => load(quiet: true));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    poll?.cancel();
    sub?.cancel();
    tabs.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Returning to the app (icon or tray) always refreshes, so an order that
    // arrived while backgrounded shows at once instead of waiting for a poll.
    if (state == AppLifecycleState.resumed) load(quiet: true);
  }

  Future<void> load({bool quiet = false}) async {
    if (!quiet) setState(() {
      loading = true;
      failed = false;
    });
    try {
      final j = await Api.call('GET', 'app/orders?limit=200');
      if (!mounted) return;
      setState(() {
        orders = j['orders'] ?? [];
        loading = false;
        failed = false;
      });
      if (kIsWeb) _ringForNewArrivals();
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('orders_cache', jsonEncode(orders));
      } catch (_) {}
    } catch (_) {
      if (!mounted) return;
      // A failed background refresh keeps showing the last good list; only
      // the first load or an explicit refresh may blank the screen.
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: brandedAppBar(T.s('orders')),
      // The pill bar sits under the app bar as a body header so it can be a
      // scrollable row of colored pills instead of cramped text tabs.
      body: Column(children: [
        _pillBar(),
        Expanded(child: _ordersBody()),
      ]),
    );
  }

  Widget _ordersBody() {
    return loading
          ? const Center(child: CircularProgressIndicator())
          : failed
              ? Center(
                  child: TextButton(
                      onPressed: load, child: Text(T.s('retry'))))
              : TabBarView(
                  controller: tabs,
                  children: [
                    for (final g in groups)
                      RefreshIndicator(
                        onRefresh: load,
                        child: Builder(builder: (ctx) {
                          final list = orders
                              .where((o) => g.contains(o['status']))
                              .toList();
                          if (list.isEmpty) {
                            return ListView(children: [
                              const SizedBox(height: 140),
                              const Icon(Icons.receipt_long,
                                  size: 56, color: kLine),
                              const SizedBox(height: 12),
                              Center(
                                  child: Text(T.s('no_orders'),
                                      style: const TextStyle(
                                          fontSize: 15, color: kMuted))),
                            ]);
                          }
                          return ListView.builder(
                            itemCount: list.length,
                            itemBuilder: (ctx, i) =>
                                OrderCard(o: list[i], onAct: act, onChanged: load),
                          );
                        }),
                      ),
                  ],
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
    return AnimatedBuilder(
      animation: tabs,
      builder: (_, __) => SizedBox(
        height: 54,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
          itemCount: defs.length,
          itemBuilder: (_, i) {
            final (key, hex) = defs[i];
            final c = Color(hex);
            final sel = tabs.index == i;
            final count =
                orders.where((o) => groups[i].contains(o['status'])).length;
            return Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: () => tabs.animateTo(i),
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

