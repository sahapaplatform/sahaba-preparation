import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/i18n.dart';
import '../../../core/theme/theme.dart';
import '../state/orders_cubit.dart';
import './order_card.dart';

export './order_card.dart';
export '../../order_sheet/presentation/order_sheet.dart';

// ===================== orders =====================

/// الطلبات مقسومة على ٤ تابات بالأسماء اللى تحت بعض. الترتيب هنا هو ترتيب
/// التابات، والـstatusTab فى الكيوبت هو رقم التاب المفتوح.
const orderGroups = [
  ['new'],
  ['confirmed', 'preparing'],
  ['ready', 'out_for_delivery'],
  ['delivered', 'cancelled'],
];

class OrdersScreen extends StatelessWidget {
  final List<dynamic>? cachedOrders;
  const OrdersScreen({super.key, this.cachedOrders});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => OrdersCubit(cachedOrders: cachedOrders),
      child: const _OrdersView(),
    );
  }
}

class _OrdersView extends StatelessWidget {
  const _OrdersView();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<OrdersCubit>();
    return BlocBuilder<OrdersCubit, OrdersState>(
      builder: (context, state) => Scaffold(
        appBar: brandedAppBar(T.s('orders')),
        // The pill bar sits under the app bar as a body header so it can be a
        // scrollable row of colored pills instead of cramped text tabs.
        body: Column(children: [
          if (state.offline)
            Container(
              width: double.infinity,
              color: kAmberSoft,
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
              child: Text(T.s('offline_banner'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: AppText.fs12_5, color: kAmberInk)),
            ),
          if (state.planInfo?['cap_reached'] == true)
            Container(
              width: double.infinity,
              color: kDangerSoft,
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
              child: Text(
                  T.s('cap_banner')
                      .replaceAll('{n}', '${state.planInfo!['monthly_order_cap'] ?? ''}'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: AppText.fs12_5, color: kDangerInk)),
            ),
          _pillBar(context, state),
          Expanded(child: _ordersBody(context, state, cubit)),
        ]),
      ),
    );
  }

  Widget _ordersBody(
      BuildContext context, OrdersState state, OrdersCubit cubit) {
    if (state.loading) return const Center(child: CircularProgressIndicator());
    if (state.failed) {
      return Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(T.s('load_failed')),
        TextButton(onPressed: cubit.load, child: Text(T.s('retry'))),
      ]));
    }
    // One page renders at a time with a quick fade. The old swipe view
    // composited two full pages every frame, which lagged hard on phone
    // browsers; this switches instantly.
    final g = orderGroups[state.statusTab];
    final list = state.orders.where((o) => g.contains(o['status'])).toList();
    final Widget page = list.isEmpty
        ? ListView(children: [
            const SizedBox(height: 140),
            const Icon(Icons.receipt_long, size: 56, color: kLine),
            const SizedBox(height: AppSpacing.s12),
            Center(
                child: Text(T.s('no_orders'),
                    style: const TextStyle(fontSize: AppText.fs15, color: kMuted))),
          ])
        : ListView.builder(
            itemCount: list.length,
            itemBuilder: (ctx, i) =>
                OrderCard(o: list[i], onAct: cubit.act, onChanged: cubit.load),
          );
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 140),
      child: KeyedSubtree(
        key: ValueKey(state.statusTab),
        child: RefreshIndicator(onRefresh: cubit.load, child: page),
      ),
    );
  }

  // Colored status pills (scrollable so long labels never clip on phones),
  // each with a live count of its orders.
  Widget _pillBar(BuildContext context, OrdersState state) {
    const defs = [
      ('tab_new', 0xFFD97706),
      ('tab_active', 0xFF7C3AED),
      ('tab_last', 0xFF0E7490),
      ('tab_done', 0xFF4B5563),
    ];
    return SizedBox(
        height: 54,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
          itemCount: defs.length,
          itemBuilder: (_, i) {
            final (key, hex) = defs[i];
            final c = Color(hex);
            final sel = state.statusTab == i;
            final count = state.orders
                .where((o) => orderGroups[i].contains(o['status']))
                .length;
            return Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: InkWell(
                borderRadius: BorderRadius.circular(AppSizes.pill),
                onTap: () => context.read<OrdersCubit>().selectTab(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: sel ? c.withValues(alpha: .12) : Colors.white,
                    borderRadius: BorderRadius.circular(AppSizes.pill),
                    border: Border.all(color: sel ? c : kLine),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Container(
                        width: 8,
                        height: 8,
                        decoration:
                            BoxDecoration(color: c, shape: BoxShape.circle)),
                    const SizedBox(width: AppSpacing.s7),
                    Text(T.s(key),
                        style: TextStyle(
                            fontSize: AppText.fs13_5,
                            fontWeight:
                                sel ? FontWeight.w700 : FontWeight.w500,
                            color: sel ? c : kMuted)),
                    if (count > 0) ...[
                      const SizedBox(width: AppSpacing.s7),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 1),
                        decoration: BoxDecoration(
                            color: sel ? c : kLine,
                            borderRadius: BorderRadius.circular(AppSizes.pill)),
                        child: Text('$count',
                            style: TextStyle(
                                fontSize: AppText.fs11,
                                fontWeight: FontWeight.w700,
                                color: sel ? Colors.white : kMuted)),
                      ),
                    ],
                  ]),
                ),
              ),
            );
          },
        ),
      );
  }
}
