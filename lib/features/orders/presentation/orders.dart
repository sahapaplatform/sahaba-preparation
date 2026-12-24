import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/i18n.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_views.dart';
import '../../../core/widgets/loading_view.dart';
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
          // البانر للبيانات القديمة اللي لسه معروضة. لو الشاشة فاضية،
          // شاشة الفشل تحت هي اللي بتقول الرسالة (مش الاتنين مع بعض).
          if (state.failure != null && state.orders.isNotEmpty)
            ErrorBanner(failure: state.failure!),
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
    if (state.loading) return const LoadingView();
    if (state.failed) {
      return LoadFailedView(onRetry: cubit.load, failure: state.failure);
    }
    // One page renders at a time with a quick fade. The old swipe view
    // composited two full pages every frame, which lagged hard on phone
    // browsers; this switches instantly.
    final g = orderGroups[state.statusTab];
    // الأوردر الملغي بيتشال من القايمة والعدّاد فورًا — قبل كده العدّاد
    // كان بيزيد واحد لحظة الإلغاء ويرجع صح بعد reload.
    final list = liveOrders(state.orders).where((o) => g.contains(o['status'])).toList();
    // العدّاد من السيرفر بيعدّ الجدول كله، والقايمة نافذة (كل الحيّة + أحدث
    // المنتهية). لو التاب فيه أكتر من اللى اتحمّل نقولها صريحة تحت القايمة
    // بدل ما الرقم يبان غلط (صف 8196).
    // العدّاد من السيرفر بيعدّ الجدول كله — بما فيه الملغي، والملغي بيتشال من
    // القايمة بالتصميم (طلب أحمد). فالمقارنة بتتعمل مع الحالات اللى بتتعرض
    // فعلاً، وإلا تاب «منتهي» يفضل يقول «بيعرض ٤٦ من ٣٣٤» للأبد ومش قادر
    // يوصل للـ٣٣٤ أصلًا.
    final shownStatuses = [
      for (final s in g)
        if (!goneOrderStatuses.contains(s)) s
    ];
    final total = state.counts.isEmpty
        ? list.length
        : tabCount(state.counts, shownStatuses);
    final remaining = total - list.length;
    // التحميل الكامل بيجيب أحدث نافذة من المنتهية بس، والباقى بيتحمّل بالصفحات
    // (next_since/next_id). التابات الحيّة كلها بترجع كاملة، فمحتاجة الباجينيشن.
    final canPage = remaining > 0 && state.statusTab == orderGroups.length - 1;
    final footer = remaining > 0
        ? T.s('shown_of_total')
            .replaceAll('{n}', '${list.length}')
            .replaceAll('{total}', '$total')
        : null;
    final Widget page = list.isEmpty && footer == null
        ? EmptyState(icon: Icons.receipt_long, text: T.s('no_orders'))
        : ListView.builder(
            itemCount: list.length + (footer == null ? 0 : 1),
            itemBuilder: (ctx, i) => i >= list.length
                ? Padding(
                    padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.s12, horizontal: AppSpacing.s12),
                    child: Column(children: [
                      Text(footer!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: AppText.fs11, color: kMuted)),
                      if (canPage) ...[
                        const SizedBox(height: AppSpacing.s4),
                        state.loadingMore
                            ? const Padding(
                                padding: EdgeInsets.all(AppSpacing.s8),
                                child: SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2)),
                              )
                            : TextButton(
                                onPressed: cubit.loadMoreFinished,
                                child: Text(T.s('load_more'),
                                    style: const TextStyle(
                                        fontSize: AppText.fs12_5,
                                        color: kMuted)),
                              ),
                      ],
                    ]),
                  )
                : OrderCard(
                    o: list[i], onAct: cubit.act, onChanged: cubit.load),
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
            // عدّاد السيرفر لما موجود (صف 81a4): العدّ المحلي بيقرا القايمة
            // المسقوفة بس، فأوردر قديم «جديد» بيغيب عنها والرقم يفضل ثابت.
            final count = state.counts.isEmpty
                ? liveOrders(state.orders)
                    .where((o) => orderGroups[i].contains(o['status']))
                    .length
                : tabCount(state.counts, [
                    // نفس فلتر القايمة: الملغي/المرتجع مش بيتعرض تحت «منتهي»،
                    // فالعدّاد مايعدّهوش وإلا يبقى ٢ وكارت واحد ظاهر.
                    for (final s in orderGroups[i])
                      if (!goneOrderStatuses.contains(s)) s
                  ]);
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
