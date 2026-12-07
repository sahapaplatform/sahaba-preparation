import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart' as intl;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/api.dart';
import '../core/i18n.dart';
import '../core/push.dart';
import '../core/theme.dart';
import '../state/settings_cubit.dart';
import './blocked_phones.dart';
import './settings_web.dart' if (dart.library.io) 'settings_native.dart';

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

  num _n(dynamic v) => v is num ? v : num.tryParse('$v') ?? 0;

  // Read-only: shown only when there is something to bill (a fee plan, a balance or activity this month).
  // Positive amounts = the restaurant owes Sahaba, negative = Sahaba owes the restaurant.
  Widget billingCard(SettingsState state) {
    final b = state.bill;
    final sub = state.sub;
    if (b == null || b['hidden'] == true || sub == null) {
      return const SizedBox.shrink();
    }
    final type = sub['billing_type'];
    final balance = _n(b['balance']);
    final monthTotal = _n(b['month_total']);
    final cap = sub['monthly_order_cap'];
    final used = (b['subscription'] is Map) ? b['subscription']['orders_used'] : null;
    if (type == 'flat_monthly' && _n(sub['monthly_price']) == 0 && balance == 0 && monthTotal == 0 && cap == null) {
      return const SizedBox.shrink();
    }
    final mt = (b['month_totals'] is Map) ? Map<String, dynamic>.from(b['month_totals']) : <String, dynamic>{};
    num k(List<String> kinds) => kinds.fold<num>(0, (a, e) => a + _n(mt[e]));
    final rows = <MapEntry<String, num>>[
      MapEntry(T.s('bd_fees'), k(['commission', 'fixed_fee', 'over_cap_fee', 'subscription_fee', 'min_topup'])),
      MapEntry(T.s('bd_gateway'), k(['payment_fee'])),
      MapEntry(T.s('bd_online'), k(['food_credit'])),
      MapEntry(T.s('bd_discount'), k(['platform_discount'])),
      MapEntry(T.s('bd_adjust'), k(['adjustment'])),
      MapEntry(T.s('bd_settle'), k(['settlement'])),
    ].where((e) => e.value != 0).toList();

    String amt(num v) => '${v.abs().toStringAsFixed(2)} ${T.s('egp')}';
    String dirLabel(num v) => v > 0 ? T.s('owe_sahaba') : v < 0 ? T.s('sahaba_owes') : T.s('settled');
    Color dirColor(num v) => v > 0 ? kDanger : v < 0 ? kBrand : kMuted;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.receipt_long, size: 20, color: kBrand),
            const SizedBox(width: 8),
            Text(T.s('billing'),
                style: const TextStyle(
                    fontSize: 17, fontWeight: FontWeight.w800, color: kInk)),
          ]),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: dirColor(balance).withOpacity(0.08),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(dirLabel(balance),
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: dirColor(balance))),
              if (balance != 0) ...[
                const SizedBox(height: 2),
                Text(amt(balance),
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: dirColor(balance))),
              ],
            ]),
          ),
          const SizedBox(height: 12),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(T.s('month_net'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: kInk)),
            Text(monthTotal == 0 ? '0.00 ${T.s('egp')}' : '${dirLabel(monthTotal)}: ${amt(monthTotal)}',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: dirColor(monthTotal))),
          ]),
          for (final r in rows)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Flexible(child: Text(r.key, style: const TextStyle(fontSize: 13, color: kMuted))),
                // Store owner's point of view: the ledger is Sahaba's (positive = restaurant owes), so flip the sign here.
                Text('${r.value < 0 ? '+' : '-'}${amt(r.value)}',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: r.value < 0 ? kBrand : kDanger)),
              ]),
            ),
          const Divider(height: 22),
          Text('${T.s('delivered_month')}: ${b['delivered_orders'] ?? 0}', style: const TextStyle(fontSize: 13, color: kMuted)),
          if (cap != null) Text('${T.s('cap_usage')}: ${used ?? 0} / $cap', style: const TextStyle(fontSize: 13, color: kMuted)),
          const Divider(height: 22),
          // الفواتير: حركات دفتر الحساب مجمّعة بالشهر. قراءة بس من نفس نداء app/billing.
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            childrenPadding: const EdgeInsets.only(bottom: 4),
            shape: const Border(),
            collapsedShape: const Border(),
            leading: const Icon(Icons.description_outlined, size: 20, color: kBrand),
            title: Text(T.s('invoices'),
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: kInk)),
            children: _invoiceMonths(b, amt, dirColor, dirLabel),
          ),
        ]),
      ),
    );
  }

  String _kindAr(String k) => switch (k) {
        'commission' => 'عمولة',
        'fixed_fee' => 'رسم ثابت',
        'over_cap_fee' => 'رسم تجاوز السقف',
        'min_topup' => 'فرق الحد الأدنى',
        'subscription_fee' => 'رسوم اشتراك',
        'payment_fee' => 'رسوم بوابة الدفع',
        'delivery_fee' => 'رسوم توصيل',
        'food_credit' => 'تحصيل أونلاين',
        'platform_discount' => 'خصم المنصة',
        'adjustment' => 'تسوية',
        'settlement' => 'دفعة اتسددت',
        _ => k,
      };

  // الشهور من حركات دفتر الحساب نفسها (الأحدث الأول)، وكل شهر فيه إجماليه وحركاته.
  List<Widget> _invoiceMonths(
      Map<String, dynamic> b, String Function(num) amt, Color Function(num) dirColor, String Function(num) dirLabel) {
    final entries = (b['entries'] as List?)?.cast<Map>() ?? const <Map>[];
    if (entries.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Text(T.s('no_invoices'), style: const TextStyle(color: kMuted, fontSize: 13)),
        ),
      ];
    }
    final byMonth = <String, List<Map<String, dynamic>>>{};
    for (final e in entries) {
      final m = '${e['period_month'] ?? ''}'.split('T').first;
      byMonth.putIfAbsent(m, () => []).add(Map<String, dynamic>.from(e));
    }
    final months = byMonth.keys.toList()..sort((a, c) => c.compareTo(a));
    final day = intl.DateFormat('yyyy-MM-dd');
    return [
      for (final m in months) ...[
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 2),
          child: Row(children: [
            Expanded(
                child: Text(m.isEmpty ? '-' : m,
                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: kInk))),
            Builder(builder: (_) {
              final sum = byMonth[m]!.fold<num>(0, (a, e) => a + _n(e['amount']));
              return Text('${dirLabel(sum)}: ${amt(sum)}',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: dirColor(sum)));
            }),
          ]),
        ),
        for (final e in byMonth[m]!)
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Row(children: [
              Expanded(
                child: Text(
                  '${e['created_at'] == null ? '' : day.format(DateTime.parse('${e['created_at']}').toLocal())} · ${_kindAr('${e['kind']}')}'
                  '${e['order_number'] == null ? '' : ' · #${e['order_number']}'}',
                  style: const TextStyle(fontSize: 12.5, color: kMuted),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Builder(builder: (_) {
                final v = _n(e['amount']);
                // نفس منظور صاحب المتجر: الموجب فى الدفتر = عليه، فبيتعرض بالسالب.
                return Text('${v < 0 ? '+' : '-'}${amt(v)}',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: v < 0 ? kBrand : kDanger));
              }),
            ]),
          ),
      ],
    ];
  }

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
          body: ListView(padding: const EdgeInsets.all(12), children: [
            Card(
              child: ListTile(
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                      color: kBrandTint, borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.store, color: kBrand),
                ),
                title: Text(restaurantName,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
            const SizedBox(height: 12),
            Builder(builder: (context) {
              if (state.accountsHidden) return const SizedBox.shrink();
              final c = subColor(sub);
              return Card(
                color: c.withValues(alpha: 0.05),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: c.withValues(alpha: 0.35)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Icon(Icons.workspace_premium, size: 20, color: c),
                          const SizedBox(width: 8),
                          Text(T.s('subscription'),
                              style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: kInk)),
                        ]),
                        const SizedBox(height: 10),
                        if (state.loading)
                          const Center(child: CircularProgressIndicator())
                        else if (sub == null)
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
                          const SizedBox(height: 6),
                          Text(
                              '${T.s('sub_start')}: ${df.format(DateTime.parse(sub['starts_at']).toLocal())}',
                              style: const TextStyle(color: kMuted, fontSize: 13.5)),
                          Text(
                              '${T.s('sub_end')}: ${df.format(DateTime.parse(sub['ends_at']).toLocal())}',
                              style: const TextStyle(color: kMuted, fontSize: 13.5)),
                          Text(
                              '${T.s('sub_duration')}: ${sub['duration_days']} ${T.s('day_unit')}',
                              style: const TextStyle(color: kMuted, fontSize: 13.5)),
                          const SizedBox(height: 4),
                          Text(
                              '${T.s('days_left')}: ${sub['days_left']} ${T.s('day_unit')}',
                              style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: c)),
                        ],
                      ]),
                ),
              );
            }),
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: billingCard(state),
            ),
            const SizedBox(height: 12),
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
                    await unregisterPushToken();
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.clear();
                    // forceLogout deletes the device token, the realtime refresh key and the
                    // orders cache from secure storage, then opens the activation screen. The
                    // plain `Api.token = null` this used to do left the token on the device, so
                    // the next launch signed the same store back in.
                    await Api.forceLogout(notify: false);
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
