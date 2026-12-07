import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/i18n.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/loading_view.dart';
import '../../../core/widgets/error_views.dart';
import '../state/items_cubit.dart';

// ===================== items =====================
// تبويب المنيو: كل صنف وتحته مجموعات إضافاته وخياراتها، وكل صنف وكل خيار
// ليهم سويتش بيخفي/يظهر من عند العميل. الصنف بيتقفل بـ is_available على
// menu_items، والخيار بـ is_active على modifier_options — دالة المنيو العامة
// للعميل بتفلتر الاتنين، فالتغيير بيظهر للعميل على طول.

class ItemsScreen extends StatelessWidget {
  const ItemsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ItemsCubit(),
      child: const _ItemsView(),
    );
  }
}

class _ItemsView extends StatelessWidget {
  const _ItemsView();

  String _money(dynamic v) {
    final d = (v is num) ? v.toDouble() : double.tryParse('$v') ?? 0;
    return d == d.roundToDouble()
        ? '${d.toStringAsFixed(0)} ${T.s('egp')}'
        : '${d.toStringAsFixed(2)} ${T.s('egp')}';
  }

  String _price(dynamic o) {
    final p = o['price'];
    final n = p is num ? p : num.tryParse('$p') ?? 0;
    return n == 0 ? '' : '+$n ${T.s('egp')}';
  }

  Widget _thumb(dynamic it) {
    final url = '${it['image_url'] ?? ''}';
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppSizes.r12),
      child: url.isEmpty
          ? Container(
              width: 52,
              height: 52,
              color: kBrandTint,
              child: const Icon(Icons.fastfood, color: kBrand, size: 26),
            )
          : Image.network(url,
              width: 52,
              height: 52,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                  width: 52,
                  height: 52,
                  color: kBrandTint,
                  child: const Icon(Icons.fastfood, color: kBrand, size: 26))),
    );
  }

  Widget _itemTile(BuildContext context, dynamic it) {
    final cubit = context.read<ItemsCubit>();
    final groups = (it['modifier_groups'] as List?) ?? [];
    final off = it['is_available'] != true;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12, vertical: AppSpacing.s5),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 4, 10),
          child: Column(children: [
            Row(children: [
              _thumb(it),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(it['name'],
                          style: TextStyle(
                              fontSize: AppText.fs15_5,
                              fontWeight: FontWeight.w700,
                              color: off ? kMuted : kInk,
                              decoration:
                                  off ? TextDecoration.lineThrough : null)),
                      if ('${it['price'] ?? ''}'.isNotEmpty)
                        Text(_money(it['price']),
                            style: const TextStyle(
                                fontSize: AppText.fs13_5,
                                fontWeight: FontWeight.w700,
                                color: kBrand)),
                    ]),
              ),
              Switch(
                  value: it['is_available'] == true,
                  onChanged: (v) => cubit.toggle(it, v)),
            ]),
            for (final g in groups)
              Container(
                margin: const EdgeInsets.only(top: 6, right: 6),
                decoration: BoxDecoration(
                  color: kBg,
                  borderRadius: BorderRadius.circular(AppSizes.r12),
                ),
                child: Column(children: [
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(12, 2, 0, 0),
                    child: Row(children: [
                      Expanded(
                        child: Text('${g['name']}',
                            style: const TextStyle(
                                fontSize: AppText.fs12_5,
                                fontWeight: FontWeight.w800,
                                color: kBrand)),
                      ),
                      Switch(
                          value: ((g['options'] as List?) ?? [])
                              .any((o) => o['is_active'] == true),
                          onChanged: (v) => cubit.toggleGroup(g, v)),
                    ]),
                  ),
                  for (final o in (g['options'] as List?) ?? [])
                    Padding(
                      padding: const EdgeInsetsDirectional.only(start: 12),
                      child: Row(children: [
                        Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${o['name']}',
                                    style: TextStyle(
                                        fontSize: AppText.fs14,
                                        color: o['is_active'] == true
                                            ? kInk
                                            : kMuted)),
                                if (_price(o).isNotEmpty)
                                  Text(_price(o),
                                      style: const TextStyle(
                                          fontSize: AppText.fs12, color: kMuted)),
                              ]),
                        ),
                        Switch(
                            value: o['is_active'] == true,
                            onChanged: (v) => cubit.toggleOption(o, v)),
                      ]),
                    ),
                  const SizedBox(height: AppSpacing.s4),
                ]),
              ),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ItemsCubit, ItemsState>(
        // رسالة الفشل تطلع مرة واحدة لكل محاولة فاشلة.
        listenWhen: (prev, next) => next.errorTick != prev.errorTick,
        listener: (context, state) => ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(T.s('error')))),
        builder: (context, state) {
          final cats = <String, List<dynamic>>{};
          for (final it in state.items) {
            cats.putIfAbsent(it['category'] ?? '', () => []).add(it);
          }
          return Scaffold(
            appBar: brandedAppBar(T.s('items')),
            body: state.loading
                ? const LoadingView()
                : state.failed
                    ? LoadFailedView(
                        onRetry: () => context.read<ItemsCubit>().retry(),
                        failure: state.failure)
                    : state.items.isEmpty
                        ? EmptyState(text: T.s('items_empty'))
                        : RefreshIndicator(
                            onRefresh: context.read<ItemsCubit>().load,
                            child: ListView(children: [
                              for (final e in cats.entries) ...[
                                Padding(
                                  padding:
                                      const EdgeInsets.fromLTRB(16, 18, 16, 6),
                                  child: Row(children: [
                                    Text(e.key,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: AppText.fs16_5,
                                            color: kInk)),
                                    const SizedBox(width: AppSpacing.s8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: kBrandTint,
                                        borderRadius:
                                            BorderRadius.circular(AppSizes.pill),
                                      ),
                                      child: Text('${e.value.length}',
                                          style: const TextStyle(
                                              fontSize: AppText.fs12,
                                              fontWeight: FontWeight.w700,
                                              color: kBrand)),
                                    ),
                                  ]),
                                ),
                                for (final it in e.value) _itemTile(context, it),
                              ],
                            ]),
                          ),
          );
        },
      );
  }
}
