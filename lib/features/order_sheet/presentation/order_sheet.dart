import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/nav_key.dart';
import '../../../core/constants/i18n.dart';
import '../state/order_sheet_cubit.dart';
import 'order_sheet_actions.dart';
import 'order_sheet_customer.dart';
import 'order_sheet_delivery.dart';
import 'order_sheet_header.dart';
import 'order_sheet_items.dart';
import 'pickup_verify_dialog.dart';

// ===================== شيت تفاصيل الطلب =====================
// الشيت نفسه بيجمّع الأجزاء: الرأس، بيانات العميل، التوصيل، الأصناف، الدفع،
// والأزرار. كل جزء فى ملفه جوه نفس الفولدر، والحالة (سبب الإلغاء) هنا.

class OrderSheet extends StatelessWidget {
  final dynamic o;
  final Future<void> Function(String id, String action,
      {String? reason, String? pickupCode}) onAct;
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
  final Future<void> Function(String id, String action,
      {String? reason, String? pickupCode}) onAct;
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
      if (ctx != null && ctx.mounted) {
        ScaffoldMessenger.of(ctx)
            .showSnackBar(SnackBar(content: Text(T.errOf(e))));
      }
    }
  }

  // طلب استلام: الكود بيتكتب الأول، والشيت بيقفل بعد ما السيرفر يقبل التسليم.
  Future<void> _pickupDeliver() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) =>
          PickupVerifyDialog(orderId: widget.o['id'], onAct: widget.onAct),
    );
    if (ok == true && mounted) Navigator.of(context).pop();
  }

  Future<void> _confirmCancel() async {
    final reason = _reason.text.trim();
    Navigator.of(context).pop();
    try {
      await widget.onAct(widget.o['id'], 'cancelled', reason: reason);
    } catch (e) {
      final ctx = navKey.currentContext;
      if (ctx != null && ctx.mounted) {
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
    final items = (o['items'] as List?) ?? [];
    return Directionality(
      textDirection: T.lang == 'ar' ? TextDirection.rtl : TextDirection.ltr,
      child: Padding(
        padding:
            EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            OrderSheetHeader(o: o),
            OrderSheetCustomer(o: o),
            OrderSheetDelivery(o: o),
            OrderSheetItems(items: items),
            OrderSheetPayment(o: o),
            OrderSheetActions(
              o: o,
              cancelling: sheet.cancelling,
              reason: _reason,
              onNext: (action) => doAct(action),
              onPickupDeliver: _pickupDeliver,
              onConfirmCancel: _confirmCancel,
              onStartCancel: cancelFlow,
              onCancelBack: () => context.read<OrderSheetCubit>().cancelBack(),
            ),
          ]),
        ),
      ),
    );
  }
}
