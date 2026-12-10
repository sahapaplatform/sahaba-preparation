import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/nav_key.dart';
import '../../../core/constants/i18n.dart';
import '../../../core/theme/theme.dart';
import '../../orders/state/orders_cubit.dart';
import '../state/order_sheet_cubit.dart';
import '../state/order_sheet_source.dart';
import 'order_sheet_actions.dart';
import 'order_sheet_customer.dart';
import 'order_sheet_delivery.dart';
import 'order_sheet_header.dart';
import 'order_sheet_items.dart';
import 'pickup_verify_dialog.dart';

// ===================== شيت تفاصيل الطلب =====================
// الشيت نفسه بيجمّع الأجزاء: الرأس، بيانات العميل، التوصيل، الأصناف، الدفع،
// والأزرار. كل جزء فى ملفه جوه نفس الفولدر، والحالة (سبب الإلغاء) هنا.
//
// الطلب اللى بيتعرض هو الطلب الحالى من قائمة الكيوبت مش السنابشوت اللى الشيت
// اتفتح بيه: العميل بيلغى من صفحته، والحدث اللحظى بيشيل الطلب من القائمة،
// والشيت لو فضل على السنابشوت بيفضل يقول «جديد» بزرّى تأكيد/إلغاء (طلب #448).

class OrderSheet extends StatefulWidget {
  /// مصدر الطلب الحالى: الشيت بيقرا منه الطلب ويعرف الطلب خرج ليه.
  final OrderSheetSource cubit;

  /// السنابشوت اللى الكارت اتفتح بيه — أول فريم، وبديل للقراءة لو الطلب
  /// خرج من نافذة التحميل.
  final dynamic o;
  final Future<void> Function(String id, String action,
      {String? reason, String? pickupCode}) onAct;
  final Future<void> Function({bool quiet}) onChanged;
  const OrderSheet(
      {super.key,
      required this.cubit,
      required this.o,
      required this.onAct,
      required this.onChanged});

  @override
  State<OrderSheet> createState() => _OrderSheetState();
}

class _OrderSheetState extends State<OrderSheet> {
  bool _closed = false;

  String get _id => '${widget.o['id']}';

  static Map<String, dynamic>? _find(List<dynamic> orders, String id) {
    for (final x in orders) {
      if (x is Map && '${x['id']}' == id) return Map<String, dynamic>.from(x);
    }
    return null;
  }

  /// الطلب اختفى من القائمة: لو السبب إلغاء/استرداد، الشيت يقفل نفسه ويقول
  /// للمستخدم ليه. لو خرج من نافذة التحميل أو من تاب تانى، الشيت يفضل مفتوح
  /// بالقراءة بس (من غير أزرار) مع بانر إن الحالة اتغيرت.
  void _onOrdersChanged(BuildContext context, OrdersState state) {
    if (_closed) return;
    if (_find(state.orders, _id) != null) return;
    if (!widget.cubit.isGone(_id)) return;
    _closed = true;
    // الإغلاق بعد الفريم: الـlistener ممكن ينادى وقت بناء، وpop جوّه build بترمى.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final nav = navKey.currentState;
      if (nav != null && nav.canPop()) nav.pop();
      final ctx = navKey.currentContext;
      if (ctx != null && ctx.mounted) {
        ScaffoldMessenger.of(ctx).showSnackBar(
            SnackBar(content: Text(T.s('order_cancelled_snack'))));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => OrderSheetCubit(),
      child: BlocListener<OrderSheetSource, OrdersState>(
        bloc: widget.cubit,
        listenWhen: (a, b) => !identical(a.orders, b.orders),
        listener: _onOrdersChanged,
        child: BlocBuilder<OrderSheetSource, OrdersState>(
          bloc: widget.cubit,
          builder: (context, state) {
            final live = _find(state.orders, _id);
            return _OrderSheetView(
              o: live ?? widget.o,
              stale: live == null,
              onAct: widget.onAct,
              onChanged: widget.onChanged,
            );
          },
        ),
      ),
    );
  }
}

class _OrderSheetView extends StatefulWidget {
  final dynamic o;

  /// الطلب مش موجود فى القائمة دلوقتى (ومن غير إلغاء): اعرضه للقراءة بس.
  final bool stale;
  final Future<void> Function(String id, String action,
      {String? reason, String? pickupCode}) onAct;
  final Future<void> Function({bool quiet}) onChanged;
  const _OrderSheetView(
      {required this.o,
      required this.stale,
      required this.onAct,
      required this.onChanged});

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
            if (widget.stale)
              Container(
                margin: const EdgeInsets.only(bottom: AppSpacing.s12),
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s12, vertical: AppSpacing.s8),
                decoration: BoxDecoration(
                    color: kDangerSoft,
                    borderRadius: BorderRadius.circular(10)),
                child: Text(T.s('state_changed_banner'),
                    style: const TextStyle(
                        fontSize: AppText.fs12_5, color: kDangerInk)),
              ),
            OrderSheetHeader(o: o),
            OrderSheetCustomer(o: o),
            OrderSheetDelivery(o: o),
            OrderSheetItems(items: items),
            OrderSheetPayment(o: o),
            OrderSheetActions(
              o: o,
              readOnly: widget.stale,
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
