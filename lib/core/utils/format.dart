import 'package:intl/intl.dart' as intl;

import '../constants/i18n.dart';

// أدوات تنسيق مشتركة بين شاشة الطلبات وكروت/شيت الطلب.

const statusKeys = [
  'new',
  'confirmed',
  'preparing',
  'ready',
  'out_for_delivery',
  'delivered',
  'cancelled'
];

String stLabel(String s) => T.s('st_$s');

String cashLabel(dynamic o) => o['order_type'] == 'pickup'
    ? T.s('method_cash_pickup')
    : T.s('method_cash');

String money(dynamic v) {
  final d = (v is num) ? v.toDouble() : double.tryParse('$v') ?? 0;
  return d == d.roundToDouble()
      ? '${d.toStringAsFixed(0)} $kEgpSuffix'
      : '${d.toStringAsFixed(2)} $kEgpSuffix';
}

String fmtTime(String? iso) {
  if (iso == null) return '';
  final dt = DateTime.tryParse(iso)?.toLocal();
  if (dt == null) return '';
  return intl.DateFormat('yyyy-MM-dd HH:mm').format(dt);
}
