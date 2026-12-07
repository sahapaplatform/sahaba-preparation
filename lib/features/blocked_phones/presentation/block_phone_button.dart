import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/i18n.dart';
import '../../../core/theme/theme.dart';
import '../state/block_phone_cubit.dart';

/// "Block number" / "Unblock" button shown under a customer's phone in order details.
class BlockPhoneButton extends StatelessWidget {
  final String phone;
  const BlockPhoneButton({super.key, required this.phone});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => BlockPhoneCubit(phone: phone),
      child: const _BlockPhoneView(),
    );
  }
}

class _BlockPhoneView extends StatelessWidget {
  const _BlockPhoneView();

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<BlockPhoneCubit, BlockPhoneState>(
      // الرسالة (اتحظر / اتفك الحظر) تطلع مرة واحدة بعد كل عملية.
      listenWhen: (prev, next) => next.messageTick != prev.messageTick,
      listener: (context, state) {
        final key = state.messageKey;
        if (key == null) return;
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(T.s(key))));
      },
      builder: (context, state) {
        final cubit = context.read<BlockPhoneCubit>();
        final blocked = state.blockedId != null;
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // مش عارفين حالة الرقم: بنقولها بصراحة + «حاول تاني»، بدل ما نعرض
          // «حظر الرقم» والرقم أصلاً محظور.
          if (state.unknown)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Flexible(
                  child: Text(T.s('block_state_unknown'),
                      style: TextStyle(
                          fontSize: AppText.fs12_5,
                          color: Theme.of(context).hintColor)),
                ),
                TextButton(
                    onPressed: cubit.retry, child: Text(T.s('retry'))),
              ]),
            )
          else if (state.loading)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 4),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const SizedBox(
                    width: 12,
                    height: 12,
                    child: CircularProgressIndicator(strokeWidth: 1.5)),
                const SizedBox(width: AppSpacing.s8),
                Text(T.s('checking'),
                    style: TextStyle(
                        fontSize: AppText.fs12_5, color: Theme.of(context).hintColor)),
              ]),
            )
          else
            TextButton.icon(
              onPressed: state.busy ? null : cubit.toggle,
              icon: Icon(blocked ? Icons.lock_open : Icons.block, size: 16),
              label: Text(T.s(blocked ? 'unblock_phone' : 'block_phone')),
            ),
          if (state.ask)
            Container(
              margin: const EdgeInsets.only(top: 6),
              padding: const EdgeInsets.all(AppSpacing.s10),
              decoration: BoxDecoration(
                  color: kDangerTint,
                  borderRadius: BorderRadius.circular(AppSizes.r10)),
              child:
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(T.s('block_confirm')),
                const SizedBox(height: AppSpacing.s4),
                Row(children: [
                  TextButton(
                      onPressed: cubit.cancelAsk,
                      child: Text(T.s('back'))),
                  const SizedBox(width: AppSpacing.s8),
                  TextButton(
                      onPressed: cubit.toggle,
                      style: TextButton.styleFrom(foregroundColor: Colors.red),
                      child: Text(T.s('block_phone'))),
                ]),
              ]),
            ),
        ]);
      },
    );
  }
}
