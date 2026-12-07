import 'package:material_ui/material_ui.dart';

import '../network/api_error.dart';
import './i18n/strings_common.dart';
import './i18n/strings_activate.dart';
import './i18n/strings_orders.dart';
import './i18n/strings_order_sheet.dart';
import './i18n/strings_items.dart';
import './i18n/strings_hours.dart';
import './i18n/strings_billing.dart';
import './i18n/strings_settings.dart';
import './i18n/strings_blocked_phones.dart';
export './i18n/strings_common.dart';
export './i18n/strings_push.dart';
export './i18n/strings_update.dart';

// ===================== i18n =====================

// النصوص مقسّمة على ملفات أقسام فى `i18n/` — كل قسم فيه العربى والإنجليزى
// جنب بعض. المفاتيح وT.s زى ما هما، فمفيش شاشة محتاجة تتغير.

// Root language state: switching language rebuilds the app in place.
// (Pushing a new MaterialApp over the old one crashed: two apps shared one
// navigator key.)
final langNotifier = ValueNotifier<String>('ar');

class T {
  static String lang = 'ar';
  static const _m = {
    'ar': {
      ...kArCommon,
      ...kArActivate,
      ...kArOrders,
      ...kArOrderSheet,
      ...kArItems,
      ...kArHours,
      ...kArBilling,
      ...kArSettings,
      ...kArBlockedPhones,
    },
    'en': {
      ...kEnCommon,
      ...kEnActivate,
      ...kEnOrders,
      ...kEnOrderSheet,
      ...kEnItems,
      ...kEnHours,
      ...kEnBilling,
      ...kEnSettings,
      ...kEnBlockedPhones,
    },
  };
  static String s(String k) => _m[lang]?[k] ?? k;

  // One place that turns any failure into a short, clear message. Raw
  // exception text never reaches the screen.
  static String errOf(Object? e) {
    final ar = lang == 'ar';
    final type = e.runtimeType.toString();
    final text = e.toString();
    // السيرفر رد بخطأ (5xx): ده مش «مفيش نت»، والنص لازم يقول كده.
    if (e is ApiError && (e.status ?? 0) >= 500) return s('server_error');
    if (type == 'ApiError') {
      switch (text) {
        case 'RATE_LIMITED':
          return ar ? 'طلبات كتير في وقت قصير، استنى لحظة وحاول تاني' : 'Too many requests, wait a moment and try again';
        case 'UNAUTHENTICATED':
          return s('session_expired');
        case 'STORE_DEACTIVATED':
          return s('store_deactivated');
        case 'APP_CODE_DISABLED':
          return s('app_outdated');
        case 'NOT_FOUND':
        case 'ORDER_NOT_FOUND':
          return ar ? 'الطلب أو العنصر ده اتغير، حدّث الشاشة' : 'This item changed, refresh the screen';
        case 'INVALID_REQUEST':
          return ar ? 'البيانات مش مظبوطة، راجعها وحاول تاني' : 'The data is not valid, check it and try again';
        case 'PICKUP_DONE':
          return ar
              ? 'المندوب استلم الطلب خلاص، مينفعش يتلغي من هنا. لو فيه مشكلة كلّم الدعم'
              : 'The courier already picked the order up, it cannot be cancelled here. Contact support if there is a problem';
        case 'PICKUP_CODE_REQUIRED':
          return s('pickup_code_needed');
        case 'PICKUP_CODE_INVALID':
          return s('pickup_code_wrong');
        case 'CASH_COLLECT_RETIRED':
          return ar
              ? 'تحصيل الكاش بقى تلقائي عند التسليم، مفيش حاجة تتعمل هنا'
              : 'Cash is recorded automatically on delivery now, nothing to do here';
      }
      return s('error');
    }
    if (type.contains('Socket') || type.contains('Timeout') || type.contains('ClientException') || type.contains('Handshake')) {
      return ar ? 'مفيش اتصال بالإنترنت، اتأكد من الشبكة وحاول تاني' : 'No internet connection, check your network and try again';
    }
    return s('error');
  }
}
