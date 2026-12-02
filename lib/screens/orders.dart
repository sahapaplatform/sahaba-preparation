import 'dart:async';
import 'dart:convert';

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
      appBar: AppBar(
        title: Text(T.s('orders')),
        bottom: TabBar(
          controller: tabs,
          tabs: [
            Tab(text: T.s('tab_new')),
            Tab(text: T.s('tab_active')),
            Tab(text: T.s('tab_last')),
            Tab(text: T.s('tab_done')),
          ],
        ),
      ),
      body: loading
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
                ),
    );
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

