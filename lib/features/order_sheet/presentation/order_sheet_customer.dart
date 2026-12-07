import 'package:material_ui/material_ui.dart';

import '../../../core/constants/i18n.dart';
import '../../../core/theme/theme.dart';
import '../../blocked_phones/presentation/block_phone_button.dart';
import 'sheet_bits.dart';

// ===================== بيانات العميل =====================
// كارت العميل (اسم، تليفون، عنوان، زرار الحظر)، ملاحظاته، وسبب الإلغاء لو الطلب ملغى.

class OrderSheetCustomer extends StatelessWidget {
  const OrderSheetCustomer({super.key, required this.o});

  final dynamic o;

  @override
  Widget build(BuildContext context) {
    final status = o['status'];
    final addressParts = [
      o['delivery_zone_name_snapshot'],
      o['delivery_address'],
      o['address_landmark'],
      o['building_number'],
      o['floor_number'],
      o['apartment_number']
    ]
        .where((x) => x != null && '$x'.isNotEmpty)
        .map((x) => '$x')
        .join(kListSep);
    final customerNotes = '${o['customer_notes'] ?? ''}';
    var cancelReason =
        status == 'cancelled' ? '${o['cancellation_reason'] ?? ''}'.trim() : '';
    if (cancelReason == 'customer_cancelled') {
      cancelReason = T.s('cancelled_by_customer');
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      sheetSectionHeader(Icons.person_outline, T.s('customer')),
      Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s14, vertical: AppSpacing.s10),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            sheetInfoRow(
                Icons.badge_outlined,
                Text('${o['customer_name']}',
                    style: const TextStyle(
                        fontSize: AppText.fs15,
                        fontWeight: FontWeight.w700,
                        color: kInk))),
            sheetInfoRow(
                Icons.phone_outlined,
                Text('${o['customer_phone']}',
                    textDirection: TextDirection.ltr,
                    style:
                        const TextStyle(fontSize: AppText.fs14, color: kInk))),
            if (o['order_type'] == 'delivery' && addressParts.isNotEmpty)
              sheetInfoRow(
                  Icons.location_on_outlined,
                  Text(addressParts,
                      style: const TextStyle(
                          fontSize: AppText.fs13_5, height: 1.5, color: kInk))),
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
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s12, vertical: AppSpacing.s10),
          decoration: BoxDecoration(
            color: Colors.amber.shade50,
            borderRadius: BorderRadius.circular(AppSizes.r12),
            border: Border.all(color: Colors.amber.shade200),
          ),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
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
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s12, vertical: AppSpacing.s10),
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
                    style: TextStyle(
                        fontSize: AppText.fs13_5,
                        height: 1.45,
                        color: Colors.red.shade800))),
          ]),
        ),
    ]);
  }
}
