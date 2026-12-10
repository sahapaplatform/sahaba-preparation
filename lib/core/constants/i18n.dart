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
    // أي كود من السيرفر لازم يطلع رسالة عربي مفهومة، مش «حصل خطأ في الاتصال».
    // الأكواد دي متطابقة مع DB_CODES والـApiError في supabase/functions/api/core.ts.
    if (type == 'ApiError') {
      switch (text) {
        case 'UNAUTHENTICATED':
          return s('session_expired');
        case 'STORE_DEACTIVATED':
          return s('store_deactivated');
        case 'APP_CODE_DISABLED':
          return s('app_outdated');
        case 'STORE_ACCOUNTS_HIDDEN':
          return ar
              ? 'كارت الحسابات متوقف للمتجر ده. كلّم الدعم لو محتاج تعرف مستحقاتك.'
              : 'The accounts card is off for this store. Contact support if you need your balance.';
        case 'STORE_HAS_DUES':
        case 'MERCHANT_DEBT_LIMIT':
          return ar
              ? 'المتجر مش بيستقبل طلبات جديدة دلوقتي، جرّب تاني بعدين.'
              : 'This store is not accepting new orders right now, try again later.';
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
        case 'INVALID_STATUS_TRANSITION':
          return ar ? 'الطلب اتغيّر من مكان تاني (المندوب أو الإدارة). حدّث الشاشة وشوف الحالة الحالية.' : 'This order changed somewhere else (courier or admin). Refresh to see its current state.';
        case 'ORDER_CANCELLED':
          return ar
              ? 'الطلب اتلغى من العميل قبل ما تأكده.'
              : 'The customer cancelled this order before you confirmed it.';
        case 'ORDER_ALREADY_DELIVERED':
          return ar
              ? 'الطلب اتسلّم خلاص، مفيش حاجة تتعمل هنا.'
              : 'This order is already delivered, nothing to do here.';
        case 'FINISH_ORDER_FIRST':
          return ar ? 'فيه طلب مفتوح لسه، اقفله الأول وبعدين اكمّل.' : 'There is an open order, finish it first.';
        case 'NOT_ARRIVED':
        case 'NOT_PICKED_UP':
          return ar ? 'لسه مفيش استلام مؤكد للطلب ده، استنى المندوب يعلّمه.' : 'The order is not marked as picked up yet.';
        case 'OVERRIDE_REASON_REQUIRED':
        case 'REASON_REQUIRED':
        case 'CLOSURE_REASON_REQUIRED':
        case 'FAILURE_PATH_REQUIRED':
        case 'REF_REQUIRED':
          return ar ? 'لازم تكتب سبب قبل ما تكمّل.' : 'A reason is required to continue.';
        case 'ADDRESS_LOCKED':
          return ar ? 'عنوان الطلب اتقفل بعد التأكيد، مينفعش يتعدّل.' : 'The address is locked after confirmation.';
        case 'RESTAURANT_CLOSED':
        case 'STORE_NOT_ACCEPTING':
        case 'RESTAURANT_UNAVAILABLE':
          return ar ? 'المكان مش متاح دلوقتي، مش بيستقبل طلبات.' : 'The place is not available right now.';
        case 'ITEM_UNAVAILABLE':
        case 'PRICE_CHANGED':
          return ar ? 'الأصناف أو الأسعار اتغيّرت، حدّث الشاشة وراجع الطلب.' : 'Items or prices changed, refresh and review the order.';
        case 'MIN_ORDER_NOT_MET':
          return ar ? 'قيمة الطلب أقل من الحد الأدنى للمكان ده.' : 'The order total is below this place\'s minimum.';
        case 'CATEGORY_NOT_FOR_STORE':
        case 'CATEGORY_NOT_FOUND':
        case 'PLAN_LIMIT_ITEMS':
        case 'CATEGORY_NEEDS_IMAGE_OR_TEXT':
          return ar ? 'الحاجة دي مش مسموحة لخطة المكان أو للتصنيف بتاعه.' : 'This is not allowed by the place\'s plan or category.';
        case 'SETTLEMENT_EXCEEDS_BALANCE':
        case 'SETTLEMENT_NOTHING_DUE':
        case 'LEDGER_IMMUTABLE':
        case 'INVALID_AMOUNT':
        case 'PRICE_NOT_CONFIGURED':
        case 'INVALID_COUPON':
        case 'COUPON_ALREADY_USED':
        case 'COUPON_LIMIT_REACHED':
        case 'CARRY_ALREADY_EXISTS':
          return ar ? 'العملية المالية دي مش متاحة على الحساب ده دلوقتي، راجع الكشف أو كلّم الدعم.' : 'This money operation is not available on this account right now.';
        case 'PAYMENT_METHOD_UNAVAILABLE':
        case 'PAYMENT_ALREADY_STARTING':
        case 'PAYMENT_NOT_FOUND':
        case 'PAYMENT_PROVIDER_ERROR':
        case 'ALREADY_PAID':
        case 'NOT_PAYABLE':
        case 'TOO_MANY_PAYMENT_ATTEMPTS':
        case 'INVALID_WALLET_PHONE':
        case 'REFUND_ALREADY_REQUESTED':
        case 'PAYMENT_REFERENCE_DUPLICATE':
        case 'PAYMENT_DIRECTION_REQUIRED':
        case 'PAYMENT_DIRECTION_INVALID':
          return ar ? 'فيه مشكلة في دفع الطلب ده، جرّب تاني أو كلّم الدعم.' : 'There is a payment problem on this order, try again or contact support.';
        case 'IDEMPOTENCY_CONFLICT':
        case 'IDEMPOTENCY_KEY_REQUIRED':
          return ar ? 'العملية دي اتنفّذت قبل كده، حدّث الشاشة.' : 'This was already done, refresh the screen.';
        case 'COURIER_BUSY':
        case 'COURIER_HAS_ORDER':
        case 'NOT_ASSIGNED':
        case 'NOT_CHANGEABLE':
        case 'COURIER_PAY_MAX_BELOW_MISSING':
        case 'COURIER_PAY_MISSING_ABOVE_MAX':
          return ar ? 'المندوب مش متاح أو مش متعيّن على الطلب ده.' : 'The courier is busy or not assigned to this order.';
        case 'ADS_NOT_ENABLED':
        case 'ADS_AMOUNT_MISMATCH':
        case 'ADS_BALANCE_EXCEEDED':
        case 'ADS_MIN_DAYS':
        case 'ADS_RECORD_IMMUTABLE':
        case 'CAMPAIGN_NOT_FOUND':
        case 'CAMPAIGN_NOT_PENDING':
          return ar ? 'الإعلانات مش متاحة للمكان ده دلوقتي.' : 'Ads are not available for this place right now.';
        case 'OUT_OF_RANGE':
        case 'OUT_OF_SERVICE_ZONE':
        case 'INVALID_DELIVERY_POINT':
        case 'INVALID_MAP_LINK':
        case 'INVALID_POLYGON':
        case 'LOCATION_REQUIRED':
          return ar ? 'العنوان أو الموقع بره نطاق الخدمة.' : 'The address or location is outside the service area.';
        case 'RESTAURANT_HAS_ORDERS':
        case 'RESTAURANT_HAS_HISTORY':
        case 'RESTAURANT_HAS_PAYMENTS':
        case 'AREA_IN_USE':
        case 'STORE_TYPE_IN_USE':
        case 'STORE_TYPE_MISMATCH':
        case 'QUEUE_NOT_FOUND':
          return ar ? 'مينفعش تتم العملية دي لأن فيه بيانات مرتبطة بيها.' : 'This cannot be done because related data exists.';
        case 'NOT_ADMIN':
        case 'FORBIDDEN':
        case 'MFA_REQUIRED':
        case 'PHONE_BLOCKED':
        case 'STORE_SUBSCRIPTION_HIDDEN':
        case 'SLUG_TAKEN':
        case 'WEEK_MUST_START_SATURDAY':
          return ar ? 'مالكش صلاحية للعملية دي من الحساب ده.' : 'This account does not have permission for that.';
        case 'CODE_EXPIRED':
        case 'INVALID_CODE':
          return s('activate_bad');
        case 'INVALID_REQUEST':
        case 'INVALID_JSON':
        case 'PAYLOAD_TOO_LARGE':
        case 'CONFLICT':
        case 'TOO_LATE':
        case 'INVALID_SIGNATURE':
          return ar ? 'البيانات مش مظبوطة، راجعها وحاول تاني.' : 'The data is not valid, check it and try again.';
        case 'INTERNAL':
        case 'STORAGE_ERROR':
        case 'REALTIME_UNAVAILABLE':
          return ar ? 'السيرفر مشغول دلوقتي، جرّب تاني بعد لحظة.' : 'The server is busy right now, try again in a moment.';
        case 'RATE_LIMITED':
        case 'TOO_MANY_ATTEMPTS':
          return ar ? 'طلبات كتير في وقت قصير، استنى لحظة وحاول تاني.' : 'Too many requests, wait a moment and try again.';
        case 'NOT_FOUND':
        case 'ORDER_NOT_FOUND':
        case 'RESTAURANT_NOT_FOUND':
          return ar ? 'الحاجة دي اتغيّرت أو مش موجودة، حدّث الشاشة.' : 'This item changed or does not exist, refresh the screen.';
      }
      // كود سيرفر مش معروف: برضه مش «مفيش نت».
      // كود مش معروف: الرسالة العامة (الشاشات بتستبدلها برسالتها الخاصة).
      return s('error');
    }
    if (type.contains('Socket') || type.contains('Timeout') || type.contains('ClientException') || type.contains('Handshake')) {
      return ar ? 'مفيش اتصال بالإنترنت، اتأكد من الشبكة وحاول تاني' : 'No internet connection, check your network and try again';
    }
    return s('error');
  }
}
