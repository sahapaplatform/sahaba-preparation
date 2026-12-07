import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/format.dart';
import '../../../core/constants/i18n.dart';
import '../../../app/nav_key.dart';
import '../../../core/theme/theme.dart';
import '../state/order_sheet_cubit.dart';
import '../../blocked_phones/presentation/block_phone_button.dart';

class OrderSheet extends StatelessWidget {
  final dynamic o;
  final Future<void> Function(String id, String action, {String? reason}) onAct;
  final Future<void> Function({bool quiet}) onChanged;
  const OrderSheet(
      {super.key, required this.o, required this.onAct, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => OrderSheetCubit(),
      child: _OrderSheetView(o: o, onAct: onAct, onChanged: onChanged),
    );
  }
}

class _OrderSheetView extends StatefulWidget {
  final dynamic o;
  final Future<void> Function(String id, String action, {String? reason}) onAct;
  final Future<void> Function({bool quiet}) onChanged;
  const _OrderSheetView(
      {required this.o, required this.onAct, required this.onChanged});

  @override
  State<_OrderSheetView> createState() => _OrderSheetViewState();
}

class _OrderSheetViewState extends State<_OrderSheetView> {
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> doAct(String action, {String? reason}) async {
    // The list updates optimistically, so the sheet can close at once.
    Navigator.of(context).pop();
    try {
      await widget.onAct(widget.o['id'], action, reason: reason);
    } catch (e) {
      final ctx = navKey.currentContext;
      if (ctx != null) {
        ScaffoldMessenger.of(ctx)
            .showSnackBar(SnackBar(content: Text(T.errOf(e))));
      }
    }
  }

  Future<void> _confirmCancel() async {
    final reason = _reason.text.trim();
    Navigator.of(context).pop();
    try {
      await widget.onAct(widget.o['id'], 'cancelled', reason: reason);
    } catch (e) {
      final ctx = navKey.currentContext;
      if (ctx != null) {
        ScaffoldMessenger.of(ctx)
            .showSnackBar(SnackBar(content: Text(T.errOf(e))));
      }
    }
  }

  // واحد في المرة: سبب الإلغاء بيتكتب جوه الشيت نفسه، مفيش dialog فوق الشيت.
  void cancelFlow() => context.read<OrderSheetCubit>().startCancel();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<OrderSheetCubit, OrderSheetState>(
        builder: (context, sheet) => _build(context, sheet));
  }

  Widget _build(BuildContext context, OrderSheetState sheet) {
    final o = widget.o;
    final status = o['status'];
    final method = '${o['payment_method']}';
    final methodLabel = method == 'cash'
        ? cashLabel(o)
        : method == 'wallet'
            ? T.s('method_wallet')
            : T.s('method_card');
    final items = (o['items'] as List?) ?? [];
    num numOf(dynamic v) => v is num ? v : num.tryParse('$v') ?? 0;

    // ---- status actions: one clear primary step per status ----
    final isOpen = !['delivered', 'cancelled'].contains(status);
    // Sahaba delivers: after the courier confirms pickup the store cannot cancel any more; the problem goes to
    // support as a failed-order request (admin decides). The server refuses it too.
    final cancelAllowed = isOpen &&
        !(o['delivery_by'] == 'sahaba' &&
            (o['pickup_verified_at'] != null || status == 'out_for_delivery'));
    final actionButtons = <Widget>[];
    if (isOpen) {
      String? nextAction;
      String? nextLabel;
      if (status == 'new') {
        nextAction = 'confirmed';
        nextLabel = T.s('confirm');
      } else if (status == 'confirmed') {
        nextAction = 'preparing';
        nextLabel = T.s('start_prep');
      } else if (status == 'preparing') {
        nextAction = 'ready';
        nextLabel = T.s('ready');
      } else if (status == 'ready') {
        // Sahaba delivers: the courier's pickup code moves the order to out_for_delivery, so the restaurant gets no button.
        if (!(o['delivery_by'] == 'sahaba' && o['order_type'] == 'delivery')) {
          nextAction =
              o['order_type'] == 'delivery' ? 'out_for_delivery' : 'delivered';
          nextLabel = o['order_type'] == 'delivery'
              ? T.s('out_delivery')
              : T.s('delivered');
        }
      } else if (status == 'out_for_delivery' && !(o['delivery_by'] == 'sahaba' && o['order_type'] == 'delivery')) {
        // Sahaba delivers: only the courier (delivery code) completes it, so the restaurant gets no "delivered" button.
        nextAction = 'delivered';
        nextLabel = T.s('delivered');
      }
      if (nextAction != null) {
        final a = nextAction;
        final l = nextLabel!;
        actionButtons.add(SizedBox(
          width: double.infinity,
          height: 50,
          child: FilledButton(onPressed: () => doAct(a), child: Text(l)),
        ));
      }
    }

    final addressParts = [
      o['delivery_zone_name_snapshot'],
      o['delivery_address'],
      o['address_landmark'],
      o['building_number'],
      o['floor_number'],
      o['apartment_number']
    ].where((x) => x != null && '$x'.isNotEmpty).map((x) => '$x').join(kListSep);
    final customerNotes = '${o['customer_notes'] ?? ''}';
    var cancelReason = status == 'cancelled' ? '${o['cancellation_reason'] ?? ''}'.trim() : '';
    final pickupCode = '${o['pickup_code'] ?? ''}';
    final returnCode = '${o['return_code'] ?? ''}';
    if (cancelReason == 'customer_cancelled') cancelReason = T.s('cancelled_by_customer');

    Widget secHeader(IconData icon, String t) => Padding(
          padding: const EdgeInsets.only(top: 18, bottom: 8),
          child: Row(children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                  color: kBrandSoft, borderRadius: BorderRadius.circular(AppSizes.r9)),
              child: Icon(icon, size: 17, color: kBrand),
            ),
            const SizedBox(width: AppSpacing.s8),
            Text(t,
                style: const TextStyle(
                    fontSize: AppText.fs14_5, fontWeight: FontWeight.w800, color: kInk)),
          ]),
        );

    Widget infoRow(IconData icon, Widget child) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child:
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, size: 17, color: kMuted),
            const SizedBox(width: AppSpacing.s8),
            Expanded(child: child),
          ]),
        );

    Widget totalRow(String l, String v, {bool strong = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 3.5),
          child: Row(children: [
            Text(l,
                style: TextStyle(
                    fontSize: strong ? 16 : 13.5,
                    fontWeight: strong ? FontWeight.w800 : FontWeight.w500,
                    color: strong ? kInk : kMuted)),
            const Spacer(),
            Text(v,
                style: TextStyle(
                    fontSize: strong ? 18 : 13.5,
                    fontWeight: strong ? FontWeight.w800 : FontWeight.w600,
                    color: strong ? kBrand : kInk)),
          ]),
        );

    List<Widget> itemTiles() {
      final tiles = <Widget>[];
      for (var i = 0; i < items.length; i++) {
        final it = items[i];
        tiles.add(Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                    color: kBrandSoft, borderRadius: BorderRadius.circular(AppSizes.r8)),
                child: Text('${it['quantity']}×',
                    style: const TextStyle(
                        fontSize: AppText.fs13,
                        fontWeight: FontWeight.w800,
                        color: kBrand)),
              ),
              const SizedBox(width: AppSpacing.s10),
              Expanded(
                  child: Text(
                      '${it['name']}${it['variant'] != null ? ' (${it['variant']})' : ''}',
                      style: const TextStyle(
                          fontSize: AppText.fs14_5,
                          fontWeight: FontWeight.w600,
                          height: 1.35,
                          color: kInk))),
              const SizedBox(width: AppSpacing.s8),
              Text(money(it['total_price']),
                  style: const TextStyle(
                      fontSize: AppText.fs14,
                      fontWeight: FontWeight.w700,
                      color: kInk)),
            ]),
            for (final m in (it['modifiers'] as List?) ?? [])
              Padding(
                padding: const EdgeInsetsDirectional.only(top: 3, start: 44),
                child: Row(children: [
                  Expanded(
                      child: Text('+ ${m['name']}',
                          style:
                              const TextStyle(fontSize: AppText.fs13, color: kMuted))),
                  Text(money(m['total_price']),
                      style: const TextStyle(fontSize: AppText.fs13, color: kMuted)),
                ]),
              ),
            if ((it['notes'] ?? '').toString().isNotEmpty)
              Padding(
                padding: const EdgeInsetsDirectional.only(top: 4, start: 44),
                child: Text('${T.s('notes')}: ${it['notes']}',
                    style: const TextStyle(
                        fontSize: AppText.fs12_5,
                        fontWeight: FontWeight.w600,
                        color: Colors.deepOrange)),
              ),
          ]),
        ));
        if (i < items.length - 1) {
          tiles.add(const Divider(height: 1, color: kLine));
        }
      }
      return tiles;
    }

    return Directionality(
      textDirection: T.lang == 'ar' ? TextDirection.rtl : TextDirection.ltr,
      child: Padding(
        padding:
            EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                    color: kLine, borderRadius: BorderRadius.circular(AppSizes.r2)),
              ),
            ),
            const SizedBox(height: AppSpacing.s14),
            Row(children: [
              Expanded(
                child: Text('${T.s('order')} #${o['order_number']}',
                    style: const TextStyle(
                        fontSize: AppText.fs22,
                        fontWeight: FontWeight.w800,
                        color: kInk)),
              ),
              statusPill(stLabel(status), statusColor('$status'),
                  fontSize: AppText.fs12_5),
            ]),
            const SizedBox(height: AppSpacing.s6),
            Row(children: [
              Icon(
                  o['order_type'] == 'pickup'
                      ? Icons.shopping_bag_outlined
                      : Icons.delivery_dining,
                  size: 16,
                  color: kMuted),
              const SizedBox(width: AppSpacing.s5),
              Text(
                  o['order_type'] == 'pickup'
                      ? T.s('pickup')
                      : T.s('delivery'),
                  style: const TextStyle(
                      fontSize: AppText.fs13_5,
                      fontWeight: FontWeight.w600,
                      color: kMuted)),
              const SizedBox(width: AppSpacing.s12),
              const Icon(Icons.access_time, size: 15, color: kMuted),
              const SizedBox(width: AppSpacing.s5),
              Text(fmtTime(o['created_at']),
                  style: const TextStyle(fontSize: AppText.fs13, color: kMuted)),
            ]),

            // ---- customer ----
            secHeader(Icons.person_outline, T.s('customer')),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: AppSpacing.s14, vertical: AppSpacing.s10),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      infoRow(
                          Icons.badge_outlined,
                          Text('${o['customer_name']}',
                              style: const TextStyle(
                                  fontSize: AppText.fs15,
                                  fontWeight: FontWeight.w700,
                                  color: kInk))),
                      infoRow(
                          Icons.phone_outlined,
                          Text('${o['customer_phone']}',
                              textDirection: TextDirection.ltr,
                              style: const TextStyle(
                                  fontSize: AppText.fs14, color: kInk))),
                      if (o['order_type'] == 'delivery' &&
                          addressParts.isNotEmpty)
                        infoRow(
                            Icons.location_on_outlined,
                            Text(addressParts,
                                style: const TextStyle(
                                    fontSize: AppText.fs13_5,
                                    height: 1.5,
                                    color: kInk))),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: BlockPhoneButton(
                            key: ValueKey('${o['customer_phone']}'),
                            phone: '${o['customer_phone']}'),
                      ),
                    ]),
              ),
            ),
            if (customerNotes.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(top: 10),
                padding:
                    const EdgeInsets.symmetric(horizontal: AppSpacing.s12, vertical: AppSpacing.s10),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(AppSizes.r12),
                  border: Border.all(color: Colors.amber.shade200),
                ),
                child:
                    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(Icons.sticky_note_2_outlined,
                      size: 17, color: Colors.amber.shade800),
                  const SizedBox(width: AppSpacing.s8),
                  Expanded(
                      child: Text(customerNotes,
                          style: TextStyle(
                              fontSize: AppText.fs13_5,
                              height: 1.45,
                              color: Colors.amber.shade900))),
                ]),
              ),

            if (cancelReason.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(top: 10),
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12, vertical: AppSpacing.s10),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(AppSizes.r12),
                  border: Border.all(color: Colors.red.shade100),
                ),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(Icons.cancel_outlined, size: 17, color: Colors.red.shade700),
                  const SizedBox(width: AppSpacing.s8),
                  Expanded(
                      child: Text('${T.s('cancel_reason')}: $cancelReason',
                          style: TextStyle(fontSize: AppText.fs13_5, height: 1.45, color: Colors.red.shade800))),
                ]),
              ),

            if (o['needs_courier'] == true && isOpen)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(top: 10),
                padding: const EdgeInsets.all(AppSpacing.s12),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(AppSizes.r12),
                  border: Border.all(color: Colors.orange.shade200),
                ),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(Icons.two_wheeler_rounded, size: 18, color: Colors.orange.shade800),
                  const SizedBox(width: AppSpacing.s8),
                  Expanded(
                      child: Text(T.s('needs_courier'),
                          style: TextStyle(fontSize: AppText.fs13_5, height: 1.45, color: Colors.orange.shade900))),
                ]),
              ),

            if ('${o['courier_name'] ?? ''}'.isNotEmpty && isOpen)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Row(children: [
                  const Icon(Icons.two_wheeler_rounded, size: 20, color: kBrand),
                  const SizedBox(width: AppSpacing.s8),
                  Text('${T.s('courier')}: ${o['courier_name']}',
                      style: const TextStyle(fontSize: AppText.fs13_5, fontWeight: FontWeight.w800, color: kInk)),
                  const SizedBox(width: AppSpacing.s10),
                  Directionality(
                      textDirection: TextDirection.ltr,
                      child: SelectableText('${o['courier_phone'] ?? ''}',
                          style: const TextStyle(fontSize: AppText.fs13_5, color: kMuted))),
                ]),
              ),

            if (pickupCode.isNotEmpty && isOpen)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(top: 10),
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12, vertical: AppSpacing.s10),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [kBrandTint, kBrandSoft]),
                  borderRadius: BorderRadius.circular(AppSizes.r14),
                  border: Border.all(color: kBrand.withOpacity(0.22)),
                ),
                child: Row(children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: const BoxDecoration(color: kBrand, shape: BoxShape.circle),
                    child: const Icon(Icons.vpn_key_rounded, size: 18, color: Colors.white),
                  ),
                  const SizedBox(width: AppSpacing.s10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(T.s('pickup_code'),
                          style: const TextStyle(fontSize: AppText.fs13, fontWeight: FontWeight.w800, color: kInk)),
                      Text(T.s('pickup_code_hint'),
                          style: const TextStyle(fontSize: AppText.fs11_5, color: kMuted)),
                    ]),
                  ),
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final ch in pickupCode.split(''))
                          Container(
                            width: 26,
                            height: 34,
                            margin: const EdgeInsets.only(left: 4),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(AppSizes.r8),
                              border: Border.all(color: kBrand.withOpacity(0.25)),
                            ),
                            child: Text(ch,
                                style: const TextStyle(fontSize: AppText.fs19, fontWeight: FontWeight.w800, color: kBrand)),
                          ),
                      ],
                    ),
                  ),
                ]),
              ),

            if (returnCode.isNotEmpty)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(top: 10),
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12, vertical: AppSpacing.s10),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(AppSizes.r14),
                  border: Border.all(color: Colors.orange.shade200),
                ),
                child: Row(children: [
                  Icon(Icons.assignment_return_outlined, size: 20, color: Colors.orange.shade800),
                  const SizedBox(width: AppSpacing.s10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(T.s('return_code'),
                          style: const TextStyle(fontSize: AppText.fs13, fontWeight: FontWeight.w800, color: kInk)),
                      Text(T.s('return_code_hint'),
                          style: const TextStyle(fontSize: AppText.fs11_5, color: kMuted)),
                    ]),
                  ),
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(returnCode,
                        style: TextStyle(fontSize: AppText.fs22, fontWeight: FontWeight.w800, letterSpacing: 3, color: Colors.orange.shade900)),
                  ),
                ]),
              ),

            // ---- items ----
            secHeader(Icons.receipt_long_outlined, T.s('items')),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: AppSpacing.s14, vertical: AppSpacing.s5),
                child: Column(children: itemTiles()),
              ),
            ),

            // ---- payment ----
            secHeader(Icons.payments_outlined, T.s('payment')),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: AppSpacing.s14, vertical: AppSpacing.s12),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(spacing: 8, runSpacing: 8, children: [
                        Chip(
                          avatar: Icon(
                              method == 'cash'
                                  ? Icons.money_outlined
                                  : method == 'wallet'
                                      ? Icons
                                          .account_balance_wallet_outlined
                                      : Icons.credit_card,
                              size: 16,
                              color: kBrand),
                          label: Text(methodLabel,
                              style: const TextStyle(
                                  fontSize: AppText.fs13, fontWeight: FontWeight.w600)),
                          backgroundColor: kBrandTint,
                          side: BorderSide.none,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppSizes.pill)),
                        ),
                        // الكاش بيتقفل لوحده عند التسليم، فالشيت لازم يبان فيه إن الطلب مدفوع
                        if ('${o['payment_status']}' == 'paid')
                          Chip(
                            avatar: Icon(Icons.check_circle_outline,
                                size: 16, color: kBrand),
                            label: Text(T.s('paid'),
                                style: const TextStyle(
                                    fontSize: AppText.fs13,
                                    fontWeight: FontWeight.w600)),
                            backgroundColor: kBrandTint,
                            side: BorderSide.none,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(AppSizes.pill)),
                          ),
                      ]),
                      const SizedBox(height: AppSpacing.s12),
                      totalRow(T.s('subtotal'), money(o['subtotal'])),
                      if (numOf(o['delivery_fee']) != 0)
                        totalRow(
                            T.s('delivery_fee'), money(o['delivery_fee'])),
                      totalRow(T.s('service_fee'), money(o['service_fee'])),
                      if (numOf(o['coupon_discount']) != 0)
                        totalRow(T.s('discount'),
                            '-${money(o['coupon_discount'])}'),
                      // Tax is part of the total but not sent separately:
                      // show what is left so the lines always add up.
                      if ((numOf(o['total']) -
                                  (numOf(o['subtotal']) +
                                      numOf(o['delivery_fee']) +
                                      numOf(o['service_fee']) -
                                      numOf(o['coupon_discount'])))
                              .abs() >=
                          0.005)
                        totalRow(
                            T.s('tax'),
                            money(numOf(o['total']) -
                                (numOf(o['subtotal']) +
                                    numOf(o['delivery_fee']) +
                                    numOf(o['service_fee']) -
                                    numOf(o['coupon_discount'])))),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Divider(height: 1, color: kLine),
                      ),
                      totalRow(T.s('total'), money(o['total']), strong: true),
                    ]),
              ),
            ),

            // ---- actions ----
            if (isOpen) ...[
              const SizedBox(height: AppSpacing.s18),
              for (var i = 0; i < actionButtons.length; i++) ...[
                if (i > 0) const SizedBox(height: AppSpacing.s8),
                actionButtons[i],
              ],
              if (cancelAllowed && !sheet.cancelling)
                Center(
                  child: TextButton(
                      onPressed: cancelFlow,
                      child: Text(T.s('cancel'),
                          style: const TextStyle(
                              color: Colors.red,
                              fontWeight: FontWeight.w600))),
                ),
              if (cancelAllowed && sheet.cancelling) ...[
                const SizedBox(height: AppSpacing.s10),
                TextField(
                  controller: _reason,
                  autofocus: true,
                  decoration: InputDecoration(
                      hintText: T.s('cancel_reason'),
                      border: const OutlineInputBorder()),
                ),
                const SizedBox(height: AppSpacing.s8),
                Row(children: [
                  Expanded(
                    child: OutlinedButton(
                        onPressed: () => context.read<OrderSheetCubit>().cancelBack(),
                        child: Text(T.s('back'))),
                  ),
                  const SizedBox(width: AppSpacing.s8),
                  Expanded(
                    child: FilledButton(
                        onPressed: _confirmCancel,
                        style:
                            FilledButton.styleFrom(backgroundColor: Colors.red),
                        child: Text(T.s('confirm_cancel'))),
                  ),
                ]),
              ],
            ] else
              const SizedBox(height: AppSpacing.s4),
          ]),
        ),
      ),
    );
  }
}
