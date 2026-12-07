import 'package:material_ui/material_ui.dart';

import '../../../core/constants/i18n.dart';
import '../../../core/theme/theme.dart';
import '../../../core/utils/format.dart';
import 'sheet_bits.dart';

// ===================== الأصناف والدفع =====================
// كارت الأصناف، وكارت الدفع (طريقة الدفع، مدفوع، والإجماليات).

class OrderSheetItems extends StatelessWidget {
  const OrderSheetItems({super.key, required this.items});

  final List<dynamic> items;

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      sheetSectionHeader(Icons.receipt_long_outlined, T.s('items')),
      Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s14, vertical: AppSpacing.s5),
          child: Column(children: sheetItemTiles(items)),
        ),
      ),
    ]);
  }
}

class OrderSheetPayment extends StatelessWidget {
  const OrderSheetPayment({super.key, required this.o});

  final dynamic o;

  @override
  Widget build(BuildContext context) {
    final method = '${o['payment_method']}';
    final methodLabel = method == 'cash'
        ? cashLabel(o)
        : method == 'wallet'
            ? T.s('method_wallet')
            : T.s('method_card');
    num numOf(dynamic v) => v is num ? v : num.tryParse('$v') ?? 0;

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      sheetSectionHeader(Icons.payments_outlined, T.s('payment')),
      Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s14, vertical: AppSpacing.s12),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Wrap(spacing: 8, runSpacing: 8, children: [
              Chip(
                avatar: Icon(
                    method == 'cash'
                        ? Icons.money_outlined
                        : method == 'wallet'
                            ? Icons.account_balance_wallet_outlined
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
                  avatar:
                      Icon(Icons.check_circle_outline, size: 16, color: kBrand),
                  label: Text(T.s('paid'),
                      style: const TextStyle(
                          fontSize: AppText.fs13, fontWeight: FontWeight.w600)),
                  backgroundColor: kBrandTint,
                  side: BorderSide.none,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppSizes.pill)),
                ),
            ]),
            const SizedBox(height: AppSpacing.s12),
            sheetTotalRow(T.s('subtotal'), money(o['subtotal'])),
            if (numOf(o['delivery_fee']) != 0)
              sheetTotalRow(T.s('delivery_fee'), money(o['delivery_fee'])),
            sheetTotalRow(T.s('service_fee'), money(o['service_fee'])),
            if (numOf(o['coupon_discount']) != 0)
              sheetTotalRow(T.s('discount'), '-${money(o['coupon_discount'])}'),
            // Tax is part of the total but not sent separately:
            // show what is left so the lines always add up.
            if ((numOf(o['total']) -
                        (numOf(o['subtotal']) +
                            numOf(o['delivery_fee']) +
                            numOf(o['service_fee']) -
                            numOf(o['coupon_discount'])))
                    .abs() >=
                0.005)
              sheetTotalRow(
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
            sheetTotalRow(T.s('total'), money(o['total']), strong: true),
          ]),
        ),
      ),
    ]);
  }
}
