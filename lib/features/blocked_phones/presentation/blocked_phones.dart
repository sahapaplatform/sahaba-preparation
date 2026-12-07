import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/i18n.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/loading_view.dart';
import '../state/blocked_phones_cubit.dart';

export '../domain/blocked_cache.dart';
export './block_phone_button.dart';

class BlockedPhonesScreen extends StatelessWidget {
  const BlockedPhonesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => BlockedPhonesCubit(),
      child: const _BlockedPhonesView(),
    );
  }
}

class _BlockedPhonesView extends StatelessWidget {
  const _BlockedPhonesView();

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<BlockedPhonesCubit, BlockedPhonesState>(
      // رسالة «اتفك الحظر» تطلع مرة واحدة بعد كل فك حظر ناجح.
      listenWhen: (prev, next) => next.unblockedTick != prev.unblockedTick,
      listener: (context, state) => ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(T.s('unblocked_done')))),
      builder: (context, state) {
        final items = state.items;
        return Scaffold(
          appBar: AppBar(title: Text(T.s('blocked_list'))),
          body: items == null
              ? const LoadingView()
              : items.isEmpty
                  ? EmptyState(text: T.s('blocked_empty'))
                  : ListView(children: [
                      for (final it in items)
                        ListTile(
                          leading: const Icon(Icons.block),
                          title: Text(it.phone),
                          trailing: TextButton(
                              onPressed: () => context
                                  .read<BlockedPhonesCubit>()
                                  .unblock(it),
                              child: Text(T.s('unblock_phone'))),
                        ),
                    ]),
        );
      },
    );
  }
}
