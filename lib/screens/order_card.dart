import 'package:flutter/material.dart';

import '../core/utils/format.dart';
import '../core/constants/i18n.dart';
import '../core/theme/theme.dart';
import '../core/services/push.dart';
import './order_sheet.dart';
import './orders.dart';

class OrderCard extends StatelessWidget {
  final dynamic o;
  final Future<void> Function(String id, String action, {String? reason}) onAct;
  final Future<void> Function({bool quiet}) onChanged;
  const OrderCard(
      {super.key, required this.o, required this.onAct, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final isCash = o['payment_method'] == 'cash';
    // A cash order that was collected reads «مدفوع», not «كاش عند الاستلام».
    final payLabel = isCash && '${o['payment_status']}' != 'paid'
        ? cashLabel(o)
        : T.s('paid');
    final isNew = o['status'] == 'new';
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
                const Icon(Icons.payments_outlined, size: 15, color: kMuted),
                const SizedBox(width: 4),
                Text(payLabel,
                    style: const TextStyle(fontSize: 13, color: kMuted)),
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
