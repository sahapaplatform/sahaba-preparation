import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' as intl;
import 'package:shared_preferences/shared_preferences.dart';

import '../api.dart';
import '../i18n.dart';
import '../push.dart';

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
                              const SizedBox(height: 120),
                              Center(child: Text(T.s('no_orders')))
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

class OrderCard extends StatelessWidget {
  final dynamic o;
  final Future<void> Function(String id, String action, {String? reason}) onAct;
  final Future<void> Function({bool quiet}) onChanged;
  const OrderCard(
      {super.key, required this.o, required this.onAct, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final isCash = o['payment_method'] == 'cash';
    final payLabel = isCash
        ? (o['payment_status'] == 'paid' ? T.s('paid') : T.s('cash_due'))
        : T.s('paid');
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: ListTile(
        onTap: () {
          // Opening the order means the kitchen saw it: stop THIS order's
          // alarm only - a newer order keeps ringing.
          if (o['status'] == 'new') stopOrderAlarmFor('${o['id']}');
          showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            builder: (_) => OrderSheet(o: o, onAct: onAct, onChanged: onChanged),
          );
        },
        title: Row(children: [
          Text('#${o['order_number']}',
              style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(width: 8),
          Chip(
            label: Text(stLabel(o['status']),
                style: const TextStyle(fontSize: 12)),
            visualDensity: VisualDensity.compact,
          ),
          const Spacer(),
          Text(money(o['total']),
              style: const TextStyle(fontWeight: FontWeight.bold)),
        ]),
        subtitle: Text(
            '${o['order_type'] == 'pickup' ? T.s('pickup') : T.s('delivery')} · $payLabel · ${o['customer_name']} · ${fmtTime(o['created_at'])}'),
      ),
    );
  }
}

class OrderSheet extends StatefulWidget {
  final dynamic o;
  final Future<void> Function(String id, String action, {String? reason}) onAct;
  final Future<void> Function({bool quiet}) onChanged;
  const OrderSheet(
      {super.key, required this.o, required this.onAct, required this.onChanged});
  @override
  State<OrderSheet> createState() => _OrderSheetState();
}

class _OrderSheetState extends State<OrderSheet> {
  Future<void> doAct(String action, {String? reason}) async {
    // The list updates optimistically, so the sheet can close at once.
    Navigator.of(context).pop();
    try {
      await widget.onAct(widget.o['id'], action, reason: reason);
    } catch (_) {
      final ctx = navKey.currentContext;
      if (ctx != null) {
        ScaffoldMessenger.of(ctx)
            .showSnackBar(SnackBar(content: Text(T.s('error'))));
      }
    }
  }

  Future<void> cancelFlow() async {
    final c = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(T.s('cancel')),
        content: TextField(
            controller: c,
            decoration: InputDecoration(hintText: T.s('cancel_reason'))),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(T.s('back'))),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              child: Text(T.s('confirm_cancel'))),
        ],
      ),
    );
    if (ok == true) await doAct('cancelled', reason: c.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.o;
    final status = o['status'];
    final method = '${o['payment_method']}';
    final methodLabel = method == 'cash'
        ? T.s('method_cash')
        : method == 'wallet'
            ? T.s('method_wallet')
            : T.s('method_card');
    final isPaid = o['payment_status'] == 'paid';
    final items = (o['items'] as List?) ?? [];
    final actions = <Widget>[];
    if (!['delivered', 'cancelled'].contains(status)) {
      if (status == 'new') {
        actions.add(FilledButton(
            onPressed: () => doAct('confirmed'),
            child: Text(T.s('confirm'))));
      }
      if (status == 'confirmed') {
        actions.add(FilledButton(
            onPressed: () => doAct('preparing'),
            child: Text(T.s('start_prep'))));
      }
      if (status == 'preparing') {
        actions.add(FilledButton(
            onPressed: () => doAct('ready'), child: Text(T.s('ready'))));
      }
      if (status == 'ready') {
        actions.add(FilledButton(
            onPressed: () => doAct(
                o['order_type'] == 'delivery' ? 'out_for_delivery' : 'delivered'),
            child: Text(o['order_type'] == 'delivery'
                ? T.s('out_delivery')
                : T.s('delivered'))));
      }
      if (status == 'out_for_delivery') {
        actions.add(FilledButton(
            onPressed: () => doAct('delivered'),
            child: Text(T.s('delivered'))));
      }
      if (method == 'cash' && !isPaid) {
        actions.add(FilledButton.tonal(
            onPressed: () => doAct('cash'),
            child: Text(T.s('cash_collect'))));
      }
      actions.add(TextButton(
          onPressed: cancelFlow,
          child:
              Text(T.s('cancel'), style: const TextStyle(color: Colors.red))));
    }

    final addressParts = [
      o['delivery_zone_name_snapshot'],
      o['delivery_address'],
      o['address_landmark'],
      o['building_number'],
      o['floor_number'],
      o['apartment_number']
    ].where((x) => x != null && '$x'.isNotEmpty).map((x) => '$x').join('، ');
    final customerNotes = '${o['customer_notes'] ?? ''}';

    Widget sec(String t) => Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 6),
        child: Text(t,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0E7A3D))));
    Widget row2(String l, String v, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(children: [
          Text(l,
              style: TextStyle(
                  fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
          const Spacer(),
          Text(v,
              style: TextStyle(
                  fontWeight: bold ? FontWeight.bold : FontWeight.normal,
                  fontSize: bold ? 16 : 14))
        ]));

    return Directionality(
      textDirection: T.lang == 'ar' ? TextDirection.rtl : TextDirection.ltr,
      child: Padding(
        padding:
            EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Text('${T.s('order')} #${o['order_number']}',
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.bold)),
              const Spacer(),
              Chip(label: Text(stLabel(status))),
            ]),
            const SizedBox(height: 2),
            Row(children: [
              Text(
                  o['order_type'] == 'pickup'
                      ? T.s('pickup')
                      : T.s('delivery'),
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(width: 10),
              const Icon(Icons.access_time, size: 14, color: Colors.black45),
              const SizedBox(width: 4),
              Text(fmtTime(o['created_at']),
                  style: const TextStyle(color: Colors.black54)),
            ]),
            sec(T.s('customer')),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        const Icon(Icons.person,
                            size: 16, color: Colors.black45),
                        const SizedBox(width: 6),
                        Expanded(
                            child: Text('${o['customer_name']}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold))),
                      ]),
                      const SizedBox(height: 4),
                      Row(children: [
                        const Icon(Icons.phone,
                            size: 16, color: Colors.black45),
                        const SizedBox(width: 6),
                        Text('${o['customer_phone']}',
                            textDirection: TextDirection.ltr),
                      ]),
                      if (o['order_type'] == 'delivery' &&
                          addressParts.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.location_on,
                                  size: 16, color: Colors.black45),
                              const SizedBox(width: 6),
                              Expanded(child: Text(addressParts)),
                            ]),
                      ],
                    ]),
              ),
            ),
            if (customerNotes.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.amber.shade200),
                ),
                child: Text('${T.s('notes')}: $customerNotes'),
              ),
            sec(T.s('items')),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(children: [
                  for (final it in items) ...[
                    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0x1A0E7A3D),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text('${it['quantity']}×',
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                          child: Text(
                              '${it['name']}${it['variant'] != null ? ' (${it['variant']})' : ''}')),
                      Text(money(it['total_price'])),
                    ]),
                    for (final m in (it['modifiers'] as List?) ?? [])
                      Padding(
                        padding:
                            const EdgeInsets.only(top: 2, right: 40, left: 40),
                        child: Row(children: [
                          Expanded(
                              child: Text('+ ${m['name']}',
                                  style: const TextStyle(
                                      fontSize: 12, color: Colors.black54))),
                          Text(money(m['total_price']),
                              style: const TextStyle(
                                  fontSize: 12, color: Colors.black54)),
                        ]),
                      ),
                    if ((it['notes'] ?? '').toString().isNotEmpty)
                      Padding(
                        padding:
                            const EdgeInsets.only(top: 2, right: 40, left: 40),
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: Text('${T.s('notes')}: ${it['notes']}',
                              style: const TextStyle(
                                  fontSize: 12, color: Colors.deepOrange)),
                        ),
                      ),
                    const SizedBox(height: 8),
                  ],
                ]),
              ),
            ),
            sec(T.s('payment')),
            Row(children: [
              Chip(
                  avatar: const Icon(Icons.payments, size: 16),
                  label: Text(methodLabel)),
              const SizedBox(width: 8),
              Chip(
                label: Text(isPaid
                    ? T.s('paid')
                    : (method == 'cash' ? T.s('cash_due') : T.s('pending'))),
                backgroundColor:
                    isPaid ? Colors.green.shade50 : Colors.orange.shade50,
              ),
            ]),
            const SizedBox(height: 8),
            row2(T.s('subtotal'), money(o['subtotal'])),
            if ((o['delivery_fee'] ?? 0) != 0)
              row2(T.s('delivery_fee'), money(o['delivery_fee'])),
            row2(T.s('service_fee'), money(o['service_fee'])),
            if ((o['coupon_discount'] ?? 0) != 0)
              row2(T.s('discount'), '-${money(o['coupon_discount'])}'),
            const Divider(height: 20),
            row2(T.s('total'), money(o['total']), bold: true),
            const SizedBox(height: 16),
            Wrap(spacing: 8, runSpacing: 8, children: actions),
          ]),
        ),
      ),
    );
  }
}
