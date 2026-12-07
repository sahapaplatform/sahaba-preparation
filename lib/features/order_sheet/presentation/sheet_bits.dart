import 'package:material_ui/material_ui.dart';

import '../../../core/constants/i18n.dart';
import '../../../core/theme/theme.dart';
import '../../../core/utils/format.dart';

// ===================== bits =====================
// قطع صغيرة بتتكرر جوه شيت الطلب: عنوان قسم، صف معلومة، صف إجمالى، وسطور الأصناف.

/// عنوان قسم جوه الشيت (أيقونة صغيرة + عنوان).
Widget sheetSectionHeader(IconData icon, String title) => Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 8),
      child: Row(children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
              color: kBrandSoft,
              borderRadius: BorderRadius.circular(AppSizes.r9)),
          child: Icon(icon, size: 17, color: kBrand),
        ),
        const SizedBox(width: AppSpacing.s8),
        Text(title,
            style: const TextStyle(
                fontSize: AppText.fs14_5,
                fontWeight: FontWeight.w800,
                color: kInk)),
      ]),
    );

/// صف معلومة: أيقونة على الشمال ونص مرن جنبها.
Widget sheetInfoRow(IconData icon, Widget child) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 17, color: kMuted),
        const SizedBox(width: AppSpacing.s8),
        Expanded(child: child),
      ]),
    );

/// صف إجمالى: العنوان على الشمال والقيمة على اليمين.
Widget sheetTotalRow(String label, String value, {bool strong = false}) =>
    Padding(
      padding: const EdgeInsets.symmetric(vertical: 3.5),
      child: Row(children: [
        Text(label,
            style: TextStyle(
                fontSize: strong ? AppText.fs16 : AppText.fs13_5,
                fontWeight: strong ? FontWeight.w800 : FontWeight.w500,
                color: strong ? kInk : kMuted)),
        const Spacer(),
        Text(value,
            style: TextStyle(
                fontSize: strong ? AppText.fs18 : AppText.fs13_5,
                fontWeight: strong ? FontWeight.w800 : FontWeight.w600,
                color: strong ? kBrand : kInk)),
      ]),
    );

/// رقم من أى حاجة جاية من السيرفر (رقم أو نص).
num _numOf(dynamic v) => v is num ? v : num.tryParse('$v') ?? 0;

/// سطور الأصناف، وبين كل صنف واللى بعده خط فاصل.
List<Widget> sheetItemTiles(List<dynamic> items) {
  final tiles = <Widget>[];
  for (var i = 0; i < items.length; i++) {
    final it = items[i];
    // الكمية لو جاية ناقصة تبقى ١، والسعر لو مفيش إجمالى بيتحسب من سعر الصنف.
    final qty = it['quantity'] == null ? 1 : _numOf(it['quantity']);
    final unitPrice = it['price'] ?? it['unit_price'];
    final lineTotal = it['total_price'] != null
        ? _numOf(it['total_price'])
        : _numOf(unitPrice) * qty;
    final qtyText = qty == qty.roundToDouble() ? '${qty.toInt()}' : '$qty';
    tiles.add(Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(
                color: kBrandSoft,
                borderRadius: BorderRadius.circular(AppSizes.r8)),
            child: Text('$qtyText×',
                style: const TextStyle(
                    fontSize: AppText.fs13,
                    fontWeight: FontWeight.w800,
                    color: kBrand)),
          ),
          const SizedBox(width: AppSpacing.s10),
          Expanded(
              child: Text(
                  '${it['name']}${it['variant'] != null ? ' (${it['variant']})' : ''}',
                  style: const TextStyle(
                      fontSize: AppText.fs14_5,
                      fontWeight: FontWeight.w600,
                      height: 1.35,
                      color: kInk))),
          const SizedBox(width: AppSpacing.s8),
          Text(money(lineTotal),
              style: const TextStyle(
                  fontSize: AppText.fs14,
                  fontWeight: FontWeight.w700,
                  color: kInk)),
        ]),
        for (final m in (it['modifiers'] as List?) ?? [])
          Padding(
            padding: const EdgeInsetsDirectional.only(top: 3, start: 44),
            child: Row(children: [
              Expanded(
                  child: Text('+ ${m['name']}',
                      style: const TextStyle(
                          fontSize: AppText.fs13, color: kMuted))),
              Text(
                  money(m['total_price'] != null
                      ? _numOf(m['total_price'])
                      : _numOf(m['price'])),
                  style:
                      const TextStyle(fontSize: AppText.fs13, color: kMuted)),
            ]),
          ),
        if ((it['notes'] ?? '').toString().isNotEmpty)
          Padding(
            padding: const EdgeInsetsDirectional.only(top: 4, start: 44),
            child: Text('${T.s('notes')}: ${it['notes']}',
                style: const TextStyle(
                    fontSize: AppText.fs12_5,
                    fontWeight: FontWeight.w600,
                    color: Colors.deepOrange)),
          ),
      ]),
    ));
    if (i < items.length - 1) {
      tiles.add(const Divider(height: 1, color: kLine));
    }
  }
  return tiles;
}
