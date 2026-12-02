import 'package:flutter/material.dart';
import 'package:intl/intl.dart' as intl;
import 'package:shared_preferences/shared_preferences.dart';

import '../api.dart';
import '../i18n.dart';
import '../push.dart';
import 'activate.dart';
import 'blocked_phones.dart';
import 'settings_web.dart' if (dart.library.io) 'settings_native.dart';

// ===================== settings / subscription =====================
// Push/alarm/battery tiles live in settings_native.dart (Android); the web
// build swaps in an empty list via the conditional import above.

class SettingsScreen extends StatefulWidget {
  final String restaurantName;
  const SettingsScreen({super.key, required this.restaurantName});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  Map<String, dynamic>? sub;
  Map<String, dynamic>? bill;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final j = await Api.call('GET', 'app/subscription');
      if (mounted) {
        setState(() {
          sub = j['subscription'] == null
              ? null
              : Map<String, dynamic>.from(j['subscription']);
          loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => loading = false);
    }
    try {
      final b = await Api.call('GET', 'app/billing');
      if (mounted) setState(() => bill = Map<String, dynamic>.from(b));
    } catch (_) {}
  }

  num _n(dynamic v) => v is num ? v : num.tryParse('$v') ?? 0;

  // Read-only: shown only when there is something to bill (a fee plan or a balance).
  Widget billingCard() {
    final b = bill;
    if (b == null || sub == null) return const SizedBox.shrink();
    final type = sub!['billing_type'];
    final balance = _n(b['balance']);
    final cap = sub!['monthly_order_cap'];
    final used = (b['subscription'] is Map) ? b['subscription']['orders_used'] : null;
    if (type == 'flat_monthly' && _n(sub!['monthly_price']) == 0 && balance == 0 && cap == null) {
      return const SizedBox.shrink();
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(T.s('billing'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text('${T.s('due_total')}: ${balance.toStringAsFixed(2)} ${T.s('egp')}',
              style: const TextStyle(fontWeight: FontWeight.bold)),
          Text('${T.s('due_month')}: ${_n(b['month_total']).toStringAsFixed(2)} ${T.s('egp')}'),
          Text('${T.s('delivered_month')}: ${b['delivered_orders'] ?? 0}'),
          if (cap != null) Text('${T.s('cap_usage')}: ${used ?? 0} / $cap'),
        ]),
      ),
    );
  }

  String subStatus(String? s) =>
      s == 'active' ? T.s('active') : s == 'expired' ? T.s('expired') : T.s('cancelled');

  @override
  Widget build(BuildContext context) {
    final df = intl.DateFormat('yyyy-MM-dd');
    return Scaffold(
      appBar: AppBar(title: Text(T.s('settings'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        ListTile(
          leading: const Icon(Icons.store),
          title: Text(widget.restaurantName),
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(T.s('subscription'),
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  if (loading)
                    const Center(child: CircularProgressIndicator())
                  else if (sub == null)
                    Text(T.s('no_sub'))
                  else ...[
                    Row(children: [
                      Text('${T.s('plan')}: ${sub!['plan_name']}'),
                      const Spacer(),
                      Chip(
                          label: Text(subStatus(sub!['status']),
                              style: const TextStyle(fontSize: 12)),
                          visualDensity: VisualDensity.compact),
                    ]),
                    Text(
                        '${T.s('sub_start')}: ${df.format(DateTime.parse(sub!['starts_at']).toLocal())}'),
                    Text(
                        '${T.s('sub_end')}: ${df.format(DateTime.parse(sub!['ends_at']).toLocal())}'),
                    Text(
                        '${T.s('sub_duration')}: ${sub!['duration_days']} ${T.s('day_unit')}'),
                    Text(
                        '${T.s('days_left')}: ${sub!['days_left']} ${T.s('day_unit')}',
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: (sub!['days_left'] as num) <= 7
                                ? Colors.red
                                : null)),
                  ],
                ]),
          ),
        ),
        billingCard(),
        const SizedBox(height: 8),
        ...nativeSettingsTiles(context, () {
          if (mounted) setState(() {});
        }),
        ListTile(
          leading: const Icon(Icons.block),
          title: Text(T.s('blocked_list')),
          onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const BlockedPhonesScreen())),
        ),
        ListTile(
          leading: const Icon(Icons.language),
          title: Text(T.s('language')),
          onTap: () async {
            T.lang = T.lang == 'ar' ? 'en' : 'ar';
            langNotifier.value = T.lang;
            final prefs = await SharedPreferences.getInstance();
            await prefs.setString('lang', T.lang);
          },
        ),
        ListTile(
          leading: const Icon(Icons.logout, color: Colors.red),
          title: Text(T.s('logout'), style: const TextStyle(color: Colors.red)),
          onTap: () async {
            await unregisterPushToken();
            final prefs = await SharedPreferences.getInstance();
            await prefs.clear();
            Api.token = null;
            if (!mounted) return;
            Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const ActivateScreen()),
                (_) => false);
          },
        ),
      ]),
    );
  }
}
