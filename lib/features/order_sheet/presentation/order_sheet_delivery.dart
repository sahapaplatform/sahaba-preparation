import 'package:material_ui/material_ui.dart';

import '../../../core/constants/i18n.dart';
import '../../../core/theme/theme.dart';

// ===================== التوصيل =====================
// تنبيه «محتاج مندوب»، بيانات المندوب، كود الاستلام، وكود الإرجاع.

class OrderSheetDelivery extends StatelessWidget {
  const OrderSheetDelivery({super.key, required this.o});

  final dynamic o;

  @override
  Widget build(BuildContext context) {
    final status = o['status'];
    final isOpen = !['delivered', 'cancelled'].contains(status);
    final pickupCode = '${o['pickup_code'] ?? ''}';
    final returnCode = '${o['return_code'] ?? ''}';

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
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
            Icon(Icons.two_wheeler_rounded,
                size: 18, color: Colors.orange.shade800),
            const SizedBox(width: AppSpacing.s8),
            Expanded(
                child: Text(T.s('needs_courier'),
                    style: TextStyle(
                        fontSize: AppText.fs13_5,
                        height: 1.45,
                        color: Colors.orange.shade900))),
          ]),
        ),
      if ('${o['courier_name'] ?? ''}'.isNotEmpty && isOpen)
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Row(children: [
            const Icon(Icons.two_wheeler_rounded, size: 20, color: kBrand),
            const SizedBox(width: AppSpacing.s8),
            Text('${T.s('courier')}: ${o['courier_name']}',
                style: const TextStyle(
                    fontSize: AppText.fs13_5,
                    fontWeight: FontWeight.w800,
                    color: kInk)),
            const SizedBox(width: AppSpacing.s10),
            Directionality(
                textDirection: TextDirection.ltr,
                child: SelectableText('${o['courier_phone'] ?? ''}',
                    style: const TextStyle(
                        fontSize: AppText.fs13_5, color: kMuted))),
          ]),
        ),
      if (pickupCode.isNotEmpty && isOpen)
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(top: 10),
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s12, vertical: AppSpacing.s10),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [kBrandTint, kBrandSoft]),
            borderRadius: BorderRadius.circular(AppSizes.r14),
            border: Border.all(color: kBrand.withValues(alpha: 0.22)),
          ),
          child: Row(children: [
            Container(
              width: 34,
              height: 34,
              decoration:
                  const BoxDecoration(color: kBrand, shape: BoxShape.circle),
              child:
                  const Icon(Icons.vpn_key_rounded, size: 18, color: Colors.white),
            ),
            const SizedBox(width: AppSpacing.s10),
            Expanded(
              child:
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(T.s('pickup_code'),
                    style: const TextStyle(
                        fontSize: AppText.fs13,
                        fontWeight: FontWeight.w800,
                        color: kInk)),
                Text(T.s('pickup_code_hint'),
                    style:
                        const TextStyle(fontSize: AppText.fs11_5, color: kMuted)),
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
                        border: Border.all(color: kBrand.withValues(alpha: 0.25)),
                      ),
                      child: Text(ch,
                          style: const TextStyle(
                              fontSize: AppText.fs19,
                              fontWeight: FontWeight.w800,
                              color: kBrand)),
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
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s12, vertical: AppSpacing.s10),
          decoration: BoxDecoration(
            color: Colors.orange.shade50,
            borderRadius: BorderRadius.circular(AppSizes.r14),
            border: Border.all(color: Colors.orange.shade200),
          ),
          child: Row(children: [
            Icon(Icons.assignment_return_outlined,
                size: 20, color: Colors.orange.shade800),
            const SizedBox(width: AppSpacing.s10),
            Expanded(
              child:
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(T.s('return_code'),
                    style: const TextStyle(
                        fontSize: AppText.fs13,
                        fontWeight: FontWeight.w800,
                        color: kInk)),
                Text(T.s('return_code_hint'),
                    style:
                        const TextStyle(fontSize: AppText.fs11_5, color: kMuted)),
              ]),
            ),
            Directionality(
              textDirection: TextDirection.ltr,
              child: Text(returnCode,
                  style: TextStyle(
                      fontSize: AppText.fs22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 3,
                      color: Colors.orange.shade900)),
            ),
          ]),
        ),
    ]);
  }
}
