import 'package:material_ui/material_ui.dart';

import '../../../core/constants/i18n.dart';
import '../../../core/theme/theme.dart';

// ===================== أزرار الشيت =====================
// خطوة واحدة واضحة حسب حالة الطلب، وزرار الإلغاء مع خانة السبب جوه الشيت.

class OrderSheetActions extends StatelessWidget {
  const OrderSheetActions({
    super.key,
    required this.o,
    this.readOnly = false,
    required this.cancelling,
    required this.reason,
    required this.onNext,
    required this.onPickupDeliver,
    required this.onConfirmCancel,
    required this.onStartCancel,
    required this.onCancelBack,
  });

  final dynamic o;

  /// الطلب مش موجود فى القائمة الحالية (خرج من نافذة التحميل أو من تاب تانى):
  /// اعرضه للقراءة بس — أى زرار هنا هيبعت حالة على طلب مش متأكدين منها.
  final bool readOnly;
  final bool cancelling;
  final TextEditingController reason;
  final void Function(String action) onNext;

  /// طلب استلام: بيفتح خانة الكود بدل ما يبعت التسليم على طول.
  final VoidCallback onPickupDeliver;
  final Future<void> Function() onConfirmCancel;
  final VoidCallback onStartCancel;
  final VoidCallback onCancelBack;

  @override
  Widget build(BuildContext context) {
    if (readOnly) return const SizedBox(height: AppSpacing.s4);
    final status = o['status'];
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
      } else if (status == 'out_for_delivery' &&
          !(o['delivery_by'] == 'sahaba' && o['order_type'] == 'delivery')) {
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
          child: FilledButton(
              onPressed: () => a == 'delivered' && o['order_type'] == 'pickup'
                  ? onPickupDeliver()
                  : onNext(a),
              child: Text(l)),
        ));
      }
    }

    if (!isOpen) return const SizedBox(height: AppSpacing.s4);

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SizedBox(height: AppSpacing.s18),
      for (var i = 0; i < actionButtons.length; i++) ...[
        if (i > 0) const SizedBox(height: AppSpacing.s8),
        actionButtons[i],
      ],
      if (cancelAllowed && !cancelling)
        Center(
          child: TextButton(
              onPressed: onStartCancel,
              child: Text(T.s('cancel'),
                  style: const TextStyle(
                      color: Colors.red, fontWeight: FontWeight.w600))),
        ),
      if (cancelAllowed && cancelling) ...[
        const SizedBox(height: AppSpacing.s10),
        TextField(
          controller: reason,
          autofocus: true,
          decoration: InputDecoration(
              hintText: T.s('cancel_reason'),
              border: const OutlineInputBorder()),
        ),
        const SizedBox(height: AppSpacing.s8),
        Row(children: [
          Expanded(
            child: OutlinedButton(
                onPressed: onCancelBack, child: Text(T.s('back'))),
          ),
          const SizedBox(width: AppSpacing.s8),
          Expanded(
            child: FilledButton(
                onPressed: onConfirmCancel,
                style: FilledButton.styleFrom(backgroundColor: Colors.red),
                child: Text(T.s('confirm_cancel'))),
          ),
        ]),
      ],
    ]);
  }
}
