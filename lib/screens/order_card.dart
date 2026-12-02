part of 'orders.dart';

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
    final isNew = o['status'] == 'new';
    final cashDue = isCash && o['payment_status'] != 'paid';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      child: Card(
        // New orders carry a warm accent so a busy kitchen spots them.
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
              color: isNew ? statusColor('new').withValues(alpha: 0.55) : kLine,
              width: isNew ? 1.4 : 1),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            // Opening the order means the kitchen saw it: stop THIS order's
            // alarm only - a newer order keeps ringing.
            if (o['status'] == 'new') stopOrderAlarmFor('${o['id']}');
            showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              constraints: const BoxConstraints(maxWidth: 720),
              builder: (_) =>
                  OrderSheet(o: o, onAct: onAct, onChanged: onChanged),
            );
          },
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 13, 14, 12),
            child: Column(children: [
              Row(children: [
                Text('#${o['order_number']}',
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w800, color: kInk)),
                const SizedBox(width: 10),
                statusPill(stLabel(o['status']), statusColor('${o['status']}')),
                const Spacer(),
                Text(money(o['total']),
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w800, color: kBrand)),
              ]),
              const SizedBox(height: 7),
              Row(children: [
                Icon(
                    o['order_type'] == 'pickup'
                        ? Icons.shopping_bag_outlined
                        : Icons.delivery_dining,
                    size: 15,
                    color: kMuted),
                const SizedBox(width: 4),
                Text(
                    o['order_type'] == 'pickup'
                        ? T.s('pickup')
                        : T.s('delivery'),
                    style: const TextStyle(fontSize: 13, color: kMuted)),
                const SizedBox(width: 10),
                Icon(Icons.payments_outlined,
                    size: 15, color: cashDue ? statusColor('new') : kMuted),
                const SizedBox(width: 4),
                Text(payLabel,
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: cashDue ? FontWeight.w700 : FontWeight.w400,
                        color: cashDue ? statusColor('new') : kMuted)),
                const Spacer(),
                const Icon(Icons.person_outline, size: 15, color: kMuted),
                const SizedBox(width: 4),
                Flexible(
                  child: Text('${o['customer_name']}',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, color: kMuted)),
                ),
                const SizedBox(width: 10),
                Text(fmtTime(o['created_at']),
                    style: const TextStyle(fontSize: 12.5, color: kMuted)),
              ]),
            ]),
          ),
        ),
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
                color: kBrand)));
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
              statusPill(stLabel(status), statusColor('$status')),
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
                      BlockPhoneButton(
                          key: ValueKey('${o['customer_phone']}'),
                          phone: '${o['customer_phone']}'),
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
                          color: kBrandSoft,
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
