import 'package:material_ui/material_ui.dart';

import '../../../core/constants/i18n.dart';
import '../../../core/theme/theme.dart';
import '../../../core/utils/format.dart';

// ===================== رأس الشيت =====================
// المقبض اللى فوق، رقم الطلب وحالته، ونوع الطلب ووقته.

class OrderSheetHeader extends StatelessWidget {
  const OrderSheetHeader({super.key, required this.o});

  final dynamic o;

  @override
  Widget build(BuildContext context) {
    final status = o['status'];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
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
        Text(o['order_type'] == 'pickup' ? T.s('pickup') : T.s('delivery'),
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
    ]);
  }
}
