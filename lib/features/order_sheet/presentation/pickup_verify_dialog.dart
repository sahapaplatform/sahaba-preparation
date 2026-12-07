import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/i18n.dart';
import '../../../core/network/api_error.dart';
import '../../../core/theme/theme.dart';

// ===================== كود استلام العميل =====================
// طلب «الاستلام من المكان» بيتقفل بكود ٤ أرقام من كارت العميل. السيرفر بيرفض
// التسليم من غير كود (409 PICKUP_CODE_REQUIRED) أو بكود غلط
// (409 PICKUP_CODE_INVALID)، فالشاشة بتسأل قبل النداء وبتفضل مفتوحة لو الكود
// غلط عشان الموظف يكتبه تاني من غير ما يعيد كل حاجة.

class PickupVerifyDialog extends StatefulWidget {
  const PickupVerifyDialog(
      {super.key, required this.orderId, required this.onAct});

  final dynamic orderId;
  final Future<void> Function(String id, String action,
      {String? reason, String? pickupCode}) onAct;

  @override
  State<PickupVerifyDialog> createState() => _PickupVerifyDialogState();
}

class _PickupVerifyDialogState extends State<PickupVerifyDialog> {
  final _code = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final code = _code.text.trim();
    if (code.length != 4) {
      setState(() => _error = T.s('pickup_code_needed'));
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onAct(widget.orderId, 'delivered', pickupCode: code);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ApiError catch (e) {
      if (!mounted) return;
      // الزرار بيرجع شغال والرسالة بتفضل جوه الخانة: الموظف يصحح ويكتب تاني.
      setState(() {
        _busy = false;
        _error = e.code == 'PICKUP_CODE_INVALID'
            ? T.s('pickup_code_wrong')
            : e.code == 'PICKUP_CODE_REQUIRED'
                ? T.s('pickup_code_needed')
                : T.errOf(e);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = T.errOf(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(T.s('pickup_verify_title'),
            style: const TextStyle(fontSize: AppText.fs16)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(T.s('pickup_verify_hint'),
              style: const TextStyle(fontSize: AppText.fs12_5, color: kMuted)),
          const SizedBox(height: AppSpacing.s12),
          TextField(
            controller: _code,
            autofocus: true,
            enabled: !_busy,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            maxLength: 4,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: const TextStyle(
                fontSize: AppText.fs22,
                letterSpacing: 10,
                fontWeight: FontWeight.w700),
            decoration: InputDecoration(
              counterText: '',
              hintText: '----',
              border: const OutlineInputBorder(),
              errorText: _error,
            ),
            onSubmitted: (_) => _submit(),
          ),
        ]),
        actions: [
          TextButton(
              onPressed: _busy ? null : () => Navigator.of(context).pop(false),
              child: Text(T.s('back'))),
          FilledButton(
              onPressed: _busy ? null : _submit,
              child: Text(T.s('pickup_verify_btn'))),
        ],
      );
}
