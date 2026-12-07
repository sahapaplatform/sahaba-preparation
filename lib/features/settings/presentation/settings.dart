import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart' as intl;
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/i18n.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/loading_view.dart';
import '../../../core/widgets/retry_button.dart';
import './billing_card.dart';
import '../state/settings_cubit.dart';
import '../../blocked_phones/presentation/blocked_phones.dart';
import './settings_web.dart' if (dart.library.io) './settings_native.dart';

// ===================== settings / subscription =====================
// Push/alarm/battery tiles live in settings_native.dart (Android); the web
// build swaps in an empty list via the conditional import above.

class SettingsScreen extends StatelessWidget {
  final String restaurantName;
  const SettingsScreen({super.key, required this.restaurantName});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => SettingsCubit(),
      child: _SettingsView(restaurantName: restaurantName),
    );
  }
}

class _SettingsView extends StatelessWidget {
  final String restaurantName;
  const _SettingsView({required this.restaurantName});

  String subStatus(String? s) =>
      s == 'active' ? T.s('active') : s == 'expired' ? T.s('expired') : T.s('cancelled');

  // Card color follows how close the expiry is, scaled to the plan length:
  // green normally, amber in the last stretch (last ~15% of the period,
  // so a monthly plan warns in its last few days), red at/past expiry.
  Color subColor(Map<String, dynamic>? cur) {
    if (cur == null) return kMuted;
    final status = '${cur['status']}';
    if (status == 'cancelled') return kMuted;
    final left = (cur['days_left'] as num?) ?? 0;
    final dur = ((cur['duration_days'] as num?) ?? 30).clamp(1, 100000);
    final warn = (dur * 0.15).ceil().clamp(2, 14);
    if (status == 'expired' || left <= 0) return kDanger;
    if (left <= warn) return kWarn;
    return kBrand;
  }

  @override
  Widget build(BuildContext context) {
    final df = intl.DateFormat('yyyy-MM-dd');
    return BlocBuilder<SettingsCubit, SettingsState>(
      builder: (context, state) {
        final sub = state.sub;
        return Scaffold(
          appBar: brandedAppBar(T.s('settings')),
          body: ListView(padding: const EdgeInsets.all(AppSpacing.s12), children: [
            Card(
              child: ListTile(
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                      color: kBrandTint, borderRadius: BorderRadius.circular(AppSizes.r12)),
                  child: const Icon(Icons.store, color: kBrand),
                ),
                title: Text(restaurantName,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
            const SizedBox(height: AppSpacing.s12),
            Builder(builder: (context) {
              if (state.accountsHidden || state.subHidden) {
                return const SizedBox.shrink();
              }
              final c = subColor(sub);
              return Card(
                color: c.withValues(alpha: 0.05),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSizes.r16),
                  side: BorderSide(color: c.withValues(alpha: 0.35)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.s16),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Icon(Icons.workspace_premium, size: 20, color: c),
                          const SizedBox(width: AppSpacing.s8),
                          Text(T.s('subscription'),
                              style: const TextStyle(
                                  fontSize: AppText.fs17,
                                  fontWeight: FontWeight.w800,
                                  color: kInk)),
                        ]),
                        const SizedBox(height: AppSpacing.s10),
                        if (state.loading)
                          const LoadingView()
                        else if (state.subFailed) ...[
                          // النداء فشل: رسالة الفشل + «حاول تاني». «مفيش اشتراك»
                          // مش هتظهر إلا لو الرد نجح والاشتراك جوه null.
                          Text(state.subError ?? T.s('sub_load_failed'),
                              style: const TextStyle(color: kMuted)),
                          const SizedBox(height: AppSpacing.s6),
                          RetryButton(
                              onPressed: () =>
                                  context.read<SettingsCubit>().retry()),
                        ] else if (sub == null)
                          Text(T.s('no_sub'),
                              style: const TextStyle(color: kMuted))
                        else ...[
                          Row(children: [
                            Expanded(
                              child: Text('${T.s('plan')}: ${sub['plan_name']}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600)),
                            ),
                            statusPill(subStatus(sub['status']), c),
                          ]),
                          const SizedBox(height: AppSpacing.s6),
                          Text(
                              '${T.s('sub_start')}: ${df.format(DateTime.parse(sub['starts_at']).toLocal())}',
                              style: const TextStyle(color: kMuted, fontSize: AppText.fs13_5)),
                          Text(
                              '${T.s('sub_end')}: ${df.format(DateTime.parse(sub['ends_at']).toLocal())}',
                              style: const TextStyle(color: kMuted, fontSize: AppText.fs13_5)),
                          Text(
                              '${T.s('sub_duration')}: ${sub['duration_days']} ${T.s('day_unit')}',
                              style: const TextStyle(color: kMuted, fontSize: AppText.fs13_5)),
                          const SizedBox(height: AppSpacing.s4),
                          Text(
                              '${T.s('days_left')}: ${sub['days_left']} ${T.s('day_unit')}',
                              style: TextStyle(
                                  fontSize: AppText.fs15,
                                  fontWeight: FontWeight.w800,
                                  color: c)),
                        ],
                      ]),
                ),
              );
            }),
            Padding(
              padding: const EdgeInsets.only(top: 12),
              // نداء الحسابات فشل: الكارت يقول الحقيقة بدل ما يختفى. اختفاء
              // كارت الحسابات معناه للمتجر إن مفيش مستحقات عليه.
              child: state.billFailed
                  ? Card(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.s16),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(children: [
                                const Icon(Icons.receipt_long,
                                    size: 20, color: kBrand),
                                const SizedBox(width: AppSpacing.s8),
                                Text(T.s('billing'),
                                    style: const TextStyle(
                                        fontSize: AppText.fs17,
                                        fontWeight: FontWeight.w800,
                                        color: kInk)),
                              ]),
                              const SizedBox(height: AppSpacing.s10),
                              Text(state.billError ?? T.s('bill_load_failed'),
                                  style: const TextStyle(color: kMuted)),
                              const SizedBox(height: AppSpacing.s6),
                              RetryButton(
                                  onPressed: () => context
                                      .read<SettingsCubit>()
                                      .retryBilling()),
                            ]),
                      ),
                    )
                  : BillingCard(
                      bill: state.bill,
                      sub: state.sub,
                      loadPage: (offset) =>
                          context.read<SettingsCubit>().entriesPage(offset),
                    ),
            ),
            const SizedBox(height: AppSpacing.s12),
            Builder(builder: (context) {
              final tiles = nativeSettingsTiles(context,
                  () => context.read<SettingsCubit>().refreshTiles());
              if (tiles.isEmpty) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Card(child: Column(children: tiles)),
              );
            }),
            Card(
              child: Column(children: [
                ListTile(
                  leading: const Icon(Icons.block),
                  title: Text(T.s('blocked_list')),
                  trailing: const Icon(Icons.chevron_left, color: kMuted),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => const BlockedPhonesScreen())),
                ),
                const Divider(height: 1, indent: 14, endIndent: 14),
                ListTile(
                  leading: const Icon(Icons.language),
                  title: Text(T.s('language')),
                  subtitle: Text(T.lang == 'ar' ? kLangNameAr : kLangNameEn),
                  onTap: () async {
                    T.lang = T.lang == 'ar' ? 'en' : 'ar';
                    langNotifier.value = T.lang;
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setString('lang', T.lang);
                  },
                ),
                const Divider(height: 1, indent: 14, endIndent: 14),
                ListTile(
                  leading: const Icon(Icons.logout, color: kDanger),
                  title: Text(T.s('logout'),
                      style: const TextStyle(color: kDanger)),
                  onTap: () async {
                    // Confirm first: an accidental tap must never log out.
                    final sure = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: Text(T.s('logout')),
                        content: Text(T.s('logout_sure')),
                        actions: [
                          TextButton(
                              onPressed: () => Navigator.pop(ctx, false),
                              child: Text(T.s('back'))),
                          FilledButton(
                              style: FilledButton.styleFrom(
                                  backgroundColor: kDanger),
                              onPressed: () => Navigator.pop(ctx, true),
                              child: Text(T.s('logout'))),
                        ],
                      ),
                    );
                    if (sure != true) return;
                    if (!context.mounted) return;
                    // الكيوبت بيفك الإشعارات وينضّف التفضيلات والتوكن والكاش
                    // من التخزين الآمن، وبعدها بيفتح شاشة التفعيل.
                    await context.read<SettingsCubit>().logout();
                  },
                ),
              ]),
            ),
          ]),
        );
      },
    );
  }
}
