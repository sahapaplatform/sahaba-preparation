import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart' as intl;

import '../../../core/constants/i18n.dart';
import '../../../core/theme/theme.dart';

// ===================== billing card (read-only) =====================
// كارت الاشتراك والحسابات + قسم «الفواتير». قراءة بس من app/subscription
// وapp/billing. اتفصل من settings.dart عشان يبقى قابل للعرض لوحده فى تست
// السكرين شوت، وبيستقبل الخرايط جاهزة من غير ما يعرف حاجة عن الـcubit.

/// كل أنواع الحركة اللي ممكن السيرفر يرجّعها. المصدر: CHECK constraint على
/// public.restaurant_billing_entries.kind في sahaba-db
/// (آخر تحديث: migration 20261208150000_ads_pause_credits_account).
/// نوع جديد في الداتابيز لازم يتضاف هنا كمان، والتست بيمسك اللي ناقص.
const billingKinds = <String>[
  'commission',
  'fixed_fee',
  'over_cap_fee',
  'subscription_fee',
  'min_topup',
  'adjustment',
  'settlement',
  'platform_discount',
  'delivery_fee',
  'food_credit',
  'payment_fee',
  'cancel_trip',
  'refund_food',
  'cancel_penalty',
  'coupon_discount',
  'ads_credit',
];

/// اسم نوع الحركة بالعربي — نفس الاسم في الكارت وفي «شوف الكل».
/// النوع اللي مش في الخريطة بيطلع بكوده الخام (مش بنخترع اسم)، بس التست
/// بيتأكد إن مفيش كود من [billingKinds] بيوصل للشاشة زي ما هو.
String billingKindAr(String k) => switch (k) {
  'commission' => 'عمولة',
  'fixed_fee' => 'رسم ثابت',
  'over_cap_fee' => 'رسم تجاوز السقف',
  'subscription_fee' => 'رسوم اشتراك',
  'min_topup' => 'فرق الحد الأدنى',
  'adjustment' => 'تسوية',
  'settlement' => 'دفعة اتسددت',
  'platform_discount' => 'خصم المنصة',
  'delivery_fee' => 'رسوم توصيل',
  'food_credit' => 'تحصيل أونلاين',
  'payment_fee' => 'رسوم بوابة الدفع',
  'cancel_trip' => 'إلغاء توصيل',
  'refund_food' => 'مرتجع أكل',
  'cancel_penalty' => 'غرامة إلغاء',
  'coupon_discount' => 'خصم كوبون',
  'ads_credit' => 'رصيد إعلانات',
  _ => k,
};

/// مكوّنات كشف الحساب اللي بتتعرض تحت الرصيد، من `month_totals` اللي السيرفر بيرجّعه.
///
/// 2026-12-09: الكارت كان بيعرض ٦ أنواع بس، وأي نوع تاني (مرتجع أكل، رصيد إعلانات،
/// غرامة إلغاء، إلغاء توصيل، رسم توصيل، خصم كوبون) كان بيتحسب في الرصيد ومايتعرضش —
/// فمجموع المكوّنات ماكانش بيطابق الإجمالي. المتجر #11 على اللايف: المعروض 251.69
/// مقابل رصيد 241.57، والفرق 10.12 = refund_food 90.12 + ads_credit −80.
/// القاعدة دلوقتي: كل نوع في month_totals ليه سطر، وأي نوع جديد مش في billingKinds
/// بيتجمع في سطر «أنواع تانية» بدل ما يختفي من المجموع.
List<MapEntry<String, num>> billingComponentRows(Map<String, dynamic> totals) {
  num n(dynamic v) => v is num ? v : num.tryParse('$v') ?? 0;
  num k(List<String> kinds) => kinds.fold<num>(0, (a, e) => a + n(totals[e]));

  final grouped = <String>[
    'commission',
    'fixed_fee',
    'over_cap_fee',
    'subscription_fee',
    'min_topup',
  ];
  final shown = <String>{
    ...grouped,
    'payment_fee',
    'food_credit',
    'platform_discount',
    'adjustment',
    'settlement',
  };

  return <MapEntry<String, num>>[
    MapEntry(T.s('bd_fees'), k(grouped)),
    MapEntry(T.s('bd_gateway'), k(['payment_fee'])),
    MapEntry(T.s('bd_online'), k(['food_credit'])),
    MapEntry(T.s('bd_discount'), k(['platform_discount'])),
    MapEntry(T.s('bd_adjust'), k(['adjustment'])),
    MapEntry(T.s('bd_settle'), k(['settlement'])),
    for (final kind in billingKinds)
      if (!shown.contains(kind)) MapEntry(billingKindAr(kind), k([kind])),
    MapEntry(
      T.s('bd_other_kinds'),
      k(totals.keys.where((x) => !billingKinds.contains(x)).toList()),
    ),
  ].where((e) => e.value != 0).toList();
}

class BillingCard extends StatelessWidget {
  const BillingCard({super.key, required this.bill, this.sub, this.loadPage});

  final Map<String, dynamic>? bill;
  final Map<String, dynamic>? sub;

  /// بترجّع (صفحة حركات، فيه كمان؟) — بتيجى من الكيوبت، والكارت مش بيعرف الـapi.
  final Future<(List<Map<String, dynamic>>, bool)> Function(int offset)?
  loadPage;

  /// الرقم زي ما السيرفر بعته، أو null لو المفتاح مش موجود أو مش رقم.
  /// بنستخدمه عشان «مش متاح» تظهر بدل صفر كذّاب: الصفر معناه «اتحسب وطلع
  /// صفر»، والمفتاح الناقص معناه «السيرفر مابلغش». الخلط بينهم هو اللي كان
  /// بيخلي الكارت يقول «الحساب متصفي» و«0.00» وهو مش عارف حاجة.
  num? _nOrNull(dynamic v) => v is num ? v : num.tryParse('$v');

  /// للمجاميع الداخلية بس (جمع أنواع الحركات): النوع الغايب منها صفر حقيقي.
  num _n(dynamic v) => _nOrNull(v) ?? 0;

  /// نص رقم للعرض: «مش متاح» لو المفتاح ناقص.
  String _numText(dynamic v) {
    final n = _nOrNull(v);
    return n == null ? T.s('not_available') : '$n';
  }

  // Positive amounts = the restaurant owes Sahaba, negative = Sahaba owes the restaurant.
  @override
  Widget build(BuildContext context) {
    final b = bill;
    final s = sub;
    if (b == null || b['hidden'] == true || s == null) {
      return const SizedBox.shrink();
    }
    final type = s['billing_type'];
    final balance = _nOrNull(b['balance']);
    final monthTotal = _nOrNull(b['month_total']);
    final cap = s['monthly_order_cap'];
    final used = (b['subscription'] is Map)
        ? b['subscription']['orders_used']
        : null;
    // الكارت بيتخفي بس لما الأرقام موجودة وكلها صفر — مش لما تكون ناقصة.
    if (type == 'flat_monthly' &&
        _n(s['monthly_price']) == 0 &&
        balance == 0 &&
        monthTotal == 0 &&
        cap == null) {
      return const SizedBox.shrink();
    }
    final mt = (b['month_totals'] is Map)
        ? Map<String, dynamic>.from(b['month_totals'])
        : null;
    final rows = billingComponentRows(mt ?? const <String, dynamic>{});

    String amt(num v) => '${v.abs().toStringAsFixed(2)} ${T.s('egp')}';
    String dirLabel(num v) => v > 0
        ? T.s('owe_sahaba')
        : v < 0
        ? T.s('sahaba_owes')
        : T.s('settled');
    Color dirColor(num v) => v > 0
        ? kDanger
        : v < 0
        ? kBrand
        : kMuted;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.receipt_long, size: 20, color: kBrand),
                const SizedBox(width: AppSpacing.s8),
                Text(
                  T.s('billing'),
                  style: const TextStyle(
                    fontSize: AppText.fs17,
                    fontWeight: FontWeight.w800,
                    color: kInk,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.s14),
              decoration: BoxDecoration(
                color: dirColor(balance ?? 0).withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(AppSizes.r14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // رصيد مش موجود = «مش متاح» رمادي، مش «الحساب متصفي» أخضر.
                  Text(
                    balance == null ? T.s('not_available') : dirLabel(balance),
                    style: TextStyle(
                      fontSize: AppText.fs14,
                      fontWeight: FontWeight.w700,
                      color: balance == null ? kMuted : dirColor(balance),
                    ),
                  ),
                  if (balance != null && balance != 0) ...[
                    const SizedBox(height: AppSpacing.s2),
                    Text(
                      amt(balance),
                      style: TextStyle(
                        fontSize: AppText.fs24,
                        fontWeight: FontWeight.w800,
                        color: dirColor(balance),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.s12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  T.s('month_net'),
                  style: const TextStyle(
                    fontSize: AppText.fs14,
                    fontWeight: FontWeight.w700,
                    color: kInk,
                  ),
                ),
                Text(
                  monthTotal == null
                      ? T.s('not_available')
                      : monthTotal == 0
                      ? '0.00 ${T.s('egp')}'
                      : '${dirLabel(monthTotal)}: ${amt(monthTotal)}',
                  style: TextStyle(
                    fontSize: AppText.fs14,
                    fontWeight: FontWeight.w800,
                    color: monthTotal == null ? kMuted : dirColor(monthTotal),
                  ),
                ),
              ],
            ),
            for (final r in rows)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        r.key,
                        style: const TextStyle(
                          fontSize: AppText.fs13,
                          color: kMuted,
                        ),
                      ),
                    ),
                    // Store owner's point of view: the ledger is Sahaba's (positive = restaurant owes), so flip the sign here.
                    Text(
                      '${r.value < 0 ? '+' : '-'}${amt(r.value)}',
                      style: TextStyle(
                        fontSize: AppText.fs13,
                        fontWeight: FontWeight.w600,
                        color: r.value < 0 ? kBrand : kDanger,
                      ),
                    ),
                  ],
                ),
              ),
            if (mt == null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      T.s('breakdown'),
                      style: const TextStyle(
                        fontSize: AppText.fs13,
                        color: kMuted,
                      ),
                    ),
                    Text(
                      T.s('not_available'),
                      style: const TextStyle(
                        fontSize: AppText.fs13,
                        color: kMuted,
                      ),
                    ),
                  ],
                ),
              ),
            const Divider(height: 22),
            Text(
              '${T.s('delivered_month')}: ${_numText(b['delivered_orders'])}',
              style: const TextStyle(fontSize: AppText.fs13, color: kMuted),
            ),
            if (cap != null)
              Text(
                '${T.s('cap_usage')}: ${_numText(used)} / $cap',
                style: const TextStyle(fontSize: AppText.fs13, color: kMuted),
              ),
            const Divider(height: 22),
            // الفواتير: حركات دفتر الحساب مجمّعة بالشهر. قراءة بس من نفس نداء app/billing.
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: const EdgeInsets.only(bottom: 4),
              shape: const Border(),
              collapsedShape: const Border(),
              leading: const Icon(
                Icons.description_outlined,
                size: 20,
                color: kBrand,
              ),
              title: Text(
                T.s('invoices'),
                style: const TextStyle(
                  fontSize: AppText.fs15,
                  fontWeight: FontWeight.w800,
                  color: kInk,
                ),
              ),
              children: _invoiceMonths(b, amt, dirColor, dirLabel),
            ),
            // القص: الـapi بيرجّع صفحة بس. لو فيه أكتر، بنقول الكام من الكام
            // ونفتح «شوف الكل» — بدل ما التاجر يفتكر إن دي كل حركاته.
            if (_total(b) > _shown(b)) ...[
              const Divider(height: 18),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _entriesLine(b),
                      style: const TextStyle(
                        fontSize: AppText.fs12_5,
                        color: kMuted,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: loadPage == null
                        ? null
                        : () => _openAll(context),
                    child: Text(T.s('see_all')),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  // «معروض ٣٠ من ١٠٠ · الإجمالي ١٢٩»: entries_total مقصوص على اللي الـapi بيرجّعه،
  // والعدد الحقيقي في entries_total_all — التاجر عايز يعرف كشفه فيه كام قيد.
  String _entriesLine(Map<String, dynamic> b) {
    final line =
        '${T.s('entries_shown')} ${_shown(b)} ${T.s('entries_of')} ${_total(b)}';
    final all = b['entries_total_all'];
    final n = all is num ? all.toInt() : null;
    return (n != null && n > _total(b))
        ? '$line · ${T.s('entries_all')} $n'
        : line;
  }

  int _shown(Map<String, dynamic> b) => (b['entries'] as List?)?.length ?? 0;
  int _total(Map<String, dynamic> b) {
    final t = b['entries_total'];
    return t is num ? t.toInt() : _shown(b);
  }

  /// العدد الحقيقي للقيود (السيرفر بيقص `entries_total` على سقف الرد وبيحط
  /// العدد الكامل في `entries_total_all`). نافذة «شوف الكل» بتقارن بيه.
  int _realTotal(Map<String, dynamic> b) {
    final t = b['entries_total_all'] ?? b['entries_total'];
    return t is num ? t.toInt() : _shown(b);
  }

  Future<void> _openAll(BuildContext context) async {
    final load = loadPage;
    if (load == null) return;
    await showDialog<void>(
      context: context,
      builder: (_) => _AllEntriesDialog(
        load: load,
        shown: _shown(bill!),
        total: _realTotal(bill!),
      ),
    );
  }

  String _kindAr(String k) => billingKindAr(k);

  // الشهور من حركات دفتر الحساب نفسها (الأحدث الأول)، وكل شهر فيه إجماليه وحركاته.
  // الشهور جاية من الـapi كـ[{month, total}] من الأحدث للأقدم، ومفيهاش الشهور
  // الفاضية. بنكمّل الفراغات لآخر ١٢ شهر عشان الخط يبقى متصل، وبنجيب حركات كل
  // شهر من entries لو موجودة.
  List<Widget> _invoiceMonths(
    Map<String, dynamic> b,
    String Function(num) amt,
    Color Function(num) dirColor,
    String Function(num) dirLabel,
  ) {
    final rawMonths = (b['months'] as List?)?.cast<Map>() ?? const <Map>[];
    final entries = (b['entries'] as List?)?.cast<Map>() ?? const <Map>[];
    final byMonth = <String, List<Map<String, dynamic>>>{};
    for (final e in entries) {
      final m = '${e['period_month'] ?? ''}'.split('T').first;
      if (m.length >= 7) {
        byMonth
            .putIfAbsent(m.substring(0, 7), () => [])
            .add(Map<String, dynamic>.from(e));
      }
    }
    final totals = <String, num>{};
    for (final m in rawMonths) {
      final key = '${m['month'] ?? ''}'.split('T').first;
      final t = _nOrNull(m['total']);
      // شهر من غير total في الرد = مش متاح، مش صفر.
      if (key.length >= 7 && t != null) totals[key.substring(0, 7)] = t;
    }
    if (totals.isEmpty && byMonth.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Text(
            T.s('no_invoices'),
            style: const TextStyle(color: kMuted, fontSize: AppText.fs13),
          ),
        ),
      ];
    }
    // خط متصل لآخر ١٢ شهر: من أحدث شهر عندنا (أو الشهر الحالى) وارجع.
    final keys = <String>{...totals.keys, ...byMonth.keys};
    var newest = DateTime.now();
    final parsed =
        keys
            .map((k) => DateTime.tryParse('$k-01'))
            .whereType<DateTime>()
            .toList()
          ..sort();
    if (parsed.isNotEmpty && parsed.last.isAfter(newest)) newest = parsed.last;
    final day = intl.DateFormat('yyyy-MM-dd');
    final out = <Widget>[];
    for (var i = 0; i < 12; i++) {
      final d = DateTime(newest.year, newest.month - i, 1);
      final k = '${d.year}-${d.month.toString().padLeft(2, '0')}';
      final total = totals[k];
      final es = byMonth[k] ?? const <Map<String, dynamic>>[];
      out.add(
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          childrenPadding: const EdgeInsets.only(bottom: 4),
          shape: const Border(),
          collapsedShape: const Border(),
          dense: true,
          // أحدث شهر فيه حركات بيفتح على طول، الباقى يتفتح بالضغط.
          initiallyExpanded: i == 0 && es.isNotEmpty,
          title: Row(
            children: [
              Expanded(
                child: Text(
                  k,
                  style: const TextStyle(
                    fontSize: AppText.fs13_5,
                    fontWeight: FontWeight.w800,
                    color: kInk,
                  ),
                ),
              ),
              // الشهور اللى مفيهاش حركات بتتعرض رمادى عشان متتلخبطش مع رقم حقيقى.
              // شهر فيه حركات ومفيش له إجمالي في الرد = «مش متاح»، مش 0.00.
              Text(
                total != null
                    ? (total == 0
                          ? '0.00 ${T.s('egp')}'
                          : '${dirLabel(total)}: ${amt(total)}')
                    : (es.isEmpty
                          ? '0.00 ${T.s('egp')}'
                          : T.s('not_available')),
                style: TextStyle(
                  fontSize: AppText.fs12_5,
                  fontWeight: FontWeight.w800,
                  color: total == null ? kMuted : dirColor(total),
                ),
              ),
            ],
          ),
          children: es.isEmpty
              ? [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      T.s('invoice_no_activity'),
                      style: const TextStyle(
                        fontSize: AppText.fs12_5,
                        color: kMuted,
                      ),
                    ),
                  ),
                ]
              : [
                  for (final e in es)
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${e['created_at'] == null ? '' : day.format(DateTime.parse('${e['created_at']}').toLocal())} · ${_kindAr('${e['kind']}')}'
                              '${e['order_number'] == null ? '' : ' · #${e['order_number']}'}',
                              style: const TextStyle(
                                fontSize: AppText.fs12_5,
                                color: kMuted,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Builder(
                            builder: (_) {
                              final v = _nOrNull(e['amount']);
                              if (v == null) {
                                return Text(
                                  T.s('not_available'),
                                  style: const TextStyle(
                                    fontSize: AppText.fs12_5,
                                    color: kMuted,
                                  ),
                                );
                              }
                              // نفس منظور صاحب المتجر: الموجب فى الدفتر = عليه، فبيتعرض بالسالب.
                              return Text(
                                '${v < 0 ? '+' : '-'}${amt(v)}',
                                style: TextStyle(
                                  fontSize: AppText.fs12_5,
                                  fontWeight: FontWeight.w600,
                                  color: v < 0 ? kBrand : kDanger,
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                ],
        ),
      );
    }
    return out;
  }
}

// ===================== شوف الكل =====================
// كل حركات الدفتر: بتتحمّل صفحة ورا صفحة من نفس `app/billing` بـoffset لحد ما
// السيرفر يقول مفيش كمان. قراءة بس، ومفيش أي رقم بيتحسب هنا — الأرقام زي ما
// السيرفر بعتها.
class _AllEntriesDialog extends StatefulWidget {
  const _AllEntriesDialog({
    required this.load,
    required this.shown,
    required this.total,
  });

  final Future<(List<Map<String, dynamic>>, bool)> Function(int offset) load;
  final int shown;

  /// العدد الحقيقي من الكارت — النافذة بتقارن بيه عشان لو السيرفر وقف قبل
  /// الآخر تقول «معروض X من Y» بدل ما تسكت على نقص.
  final int total;

  @override
  State<_AllEntriesDialog> createState() => _AllEntriesDialogState();
}

class _AllEntriesDialogState extends State<_AllEntriesDialog> {
  final List<Map<String, dynamic>> _rows = [];
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  final Set<String> _seen = {};

  /// بيضيف الصفحة وبيتجاهل أي قيد اتشاف قبل كده: الدفتر بيتحرك (قيود جديدة
  /// بتنزل فوق)، فلو صفحة اتزحزحت ممكن ترجّع صف بنفسه تاني — من غير تكرار.
  int _add(List<Map<String, dynamic>> rows) {
    var added = 0;
    for (final r in rows) {
      final key =
          '${r['id'] ?? '${r['created_at']}|${r['kind']}|${r['amount']}|${r['order_number']}'}';
      if (_seen.add(key)) {
        _rows.add(r);
        added++;
      }
    }
    return added;
  }

  Future<void> _loadAll() async {
    var offset = 0;
    // سقف أمان: ٢٠ صفحة (٢٠٠٠ قيد) — بعد كده نقول للمستخدم إن فيه أكتر.
    for (var page = 0; page < 20; page++) {
      try {
        final (rows, more) = await widget.load(offset);
        if (!mounted) return;
        setState(() {
          _add(rows);
          _loading = more && rows.isNotEmpty;
        });
        offset += rows.length;
        if (!more || rows.isEmpty) break;
      } catch (_) {
        if (!mounted) return;
        setState(() {
          _failed = true;
          _loading = false;
        });
        return;
      }
    }
    if (mounted && _loading) setState(() => _loading = false);
  }

  /// «الفواتير · ١٣٣» لما كل حاجة وصلت، و«الفواتير · ١٠٠ من ١٣٣» لو وقفنا قبل الآخر.
  String _titleText() {
    final loaded = _rows.isEmpty ? widget.shown : _rows.length;
    final t = widget.total > loaded
        ? '${T.s('invoices')} · $loaded ${T.s('entries_of')} ${widget.total}'
        : '${T.s('invoices')} · $loaded';
    return t;
  }

  /// التحميل وقف وفيه حركات ناقصة عن العدد الحقيقي: السيرفر مارجّعش أكتر.
  bool get _stoppedShort => !_loading && _rows.length < widget.total;

  num? _nOrNull(dynamic v) => v is num ? v : num.tryParse('$v');
  String _amt(num v) => '${v.abs().toStringAsFixed(2)} ${T.s('egp')}';

  @override
  Widget build(BuildContext context) {
    final day = intl.DateFormat('yyyy-MM-dd');
    return AlertDialog(
      title: Text(_titleText()),
      content: SizedBox(
        width: 520,
        height: 460,
        child: _loading && _rows.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : _failed && _rows.isEmpty
            ? Center(child: Text(T.s('bill_load_failed')))
            : Column(
                children: [
                  if (_stoppedShort)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        T
                            .s('entries_partial')
                            .replaceAll('{n}', '${_rows.length}')
                            .replaceAll('{m}', '${widget.total}'),
                        style: const TextStyle(
                          fontSize: AppText.fs12_5,
                          color: kDanger,
                        ),
                      ),
                    ),
                  Expanded(
                    child: ListView.separated(
                      itemCount: _rows.length,
                      separatorBuilder: (_, _) => const Divider(height: 12),
                      itemBuilder: (_, i) {
                        final e = _rows[i];
                        final v = _nOrNull(e['amount']);
                        return Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${e['created_at'] == null ? '' : day.format(DateTime.parse('${e['created_at']}').toLocal())}'
                                ' · ${billingKindAr('${e['kind']}')}'
                                '${e['order_number'] == null ? '' : ' · #${e['order_number']}'}',
                                style: const TextStyle(
                                  fontSize: AppText.fs12_5,
                                  color: kMuted,
                                ),
                              ),
                            ),
                            v == null
                                ? Text(
                                    T.s('not_available'),
                                    style: const TextStyle(
                                      fontSize: AppText.fs12_5,
                                      color: kMuted,
                                    ),
                                  )
                                : Text(
                                    '${v < 0 ? '+' : '-'}${_amt(v)}',
                                    style: TextStyle(
                                      fontSize: AppText.fs12_5,
                                      fontWeight: FontWeight.w600,
                                      color: v < 0 ? kBrand : kDanger,
                                    ),
                                  ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(T.s('close')),
        ),
      ],
    );
  }
}
