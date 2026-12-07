import 'package:flutter/material.dart';

// ===================== i18n =====================

// Root language state: switching language rebuilds the app in place.
// (Pushing a new MaterialApp over the old one crashed: two apps shared one
// navigator key.)
final langNotifier = ValueNotifier<String>('ar');

// نصوص بتتعرض بلغتها الأصلية أو ثابتة (مش بتتبع T.s)
const kLangNameAr = 'العربية';
const kLangNameEn = 'English';
const kListSep = '، ';
const kEgpSuffix = 'ج';
const kDaysAr = ['الأحد', 'الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت'];
const kDaysEn = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

// نصوص الإشعارات والتحديث (عربى زى ما كانت، مش بتتبع T.s)
const kPushNewOrders = 'طلبات جديدة';
const kPushNewOrdersDesc = 'إشعار بصوت عالي عند وصول طلب جديد';
const kPushOrderTitle = 'طلب جديد';
const kPushOrderBody = 'وصلك طلب جديد';
const kPushPermOff = 'إذن الإشعارات مش متفعل على النظام';
const kPushConnected = 'الإشعارات متصلة وشغالة';
const kPushNotConfigured = 'خدمة الإشعارات مش متظبطة';
const kPushConnectedService = 'متصل بخدمة الإشعارات';
const kPushLabelState = 'الحالة';
const kPushLabelProject = 'المشروع';
const kPushLabelApp = 'التطبيق';
const kPushLabelKey = 'المفتاح';
const kPushLabelDetails = 'التفاصيل';
const kPushKeyPrefix = '\u200E...';
const kPushFcmError = 'تعذر الاتصال بخدمة الإشعارات، هنحاول تاني';
const kPushWebVersion = 'نسخة المتصفح — الطلبات بتتحدث تلقائيًا';
const kPushWebStatus = 'نسخة المتصفح';
const kPushWebDetails = 'الطلبات بتتحدث تلقائيًا، والإنذار بيرن وهي الصفحة مفتوحة';

String pushAttemptNoReg(int i, int n) => 'محاولة ${i + 1}/$n: لسه مفيش تسجيل للإشعارات';
String pushAttemptFailed(int i, int n, String err) => 'محاولة ${i + 1}/$n فشلت: $err';
String pushTokenSaved(String at) => 'تمام: التوكن اتسجل $at';
String pushRegFailed(String err) => 'فشل التسجيل: $err';

// نصوص شاشة التحديث
const kUpdAvailable = 'تحديث جديد متاح';
const kUpdRequired = 'لازم تحدّث التطبيق عشان يكمل شغل.';
const kUpdOptional = 'فيه نسخة أحدث من التطبيق.';
const kUpdLater = 'لاحقاً';
const kUpdNow = 'تحديث الآن';
const kUpdUpToDate = 'التطبيق محدث لآخر نسخة ✓';
const kUpdCheckFailed = 'معرفناش نتحقق من التحديث. تأكد من النت وحاول تاني.';
const kUpdTitle = 'تحديث التطبيق';
const kUpdOk = 'تمام';

String updNotes(String notes) => notes.isEmpty ? '' : '\n$notes';

class T {
  static String lang = 'ar';
  static const _m = {
    'ar': {
      'err_generic_pull': 'حصلت مشكلة بسيطة، اسحب الشاشة للتحديث',
      'activate_wrong_app': 'الكود ده بتاع تطبيق المتجر — استخدم كود الاستقبال.',
      'app_name': 'استقبال طلبات المتجر',
      'activate_title': 'تفعيل التطبيق',
      'activate_hint': 'كود الاستقبال',
      'activate_btn': 'تفعيل',
      'activate_bad': 'الكود غلط، تأكد وحاول تاني',
      'app_outdated': 'نسخة التطبيق قديمة، حدّث الصفحة وحاول تاني',
      'store_deactivated': 'المتجر موقوف حاليًا عن العمل، مش هيستقبل طلبات. كلم الدعم.',
      'orders': 'الطلبات',
      'items': 'الأصناف',
      'hours': 'المواعيد',
      'settings': 'الإعدادات',
      'tab_new': 'جديد',
      'tab_active': 'قيد التنفيذ',
      'tab_last': 'جاهز/في الطريق',
      'tab_done': 'منتهي',
      'no_orders': 'مفيش طلبات هنا',
      'confirm': 'تأكيد الطلب',
      'start_prep': 'بدء التحضير',
      'ready': 'الطلب جاهز',
      'out_delivery': 'خرج للتوصيل',
      'delivered': 'تم التسليم',
      'cancel': 'إلغاء الطلب',
      'cancel_reason': 'سبب الإلغاء',
      'cancelled_by_customer': 'العميل لغى الطلب',
      'courier': 'المندوب',
      'needs_courier': 'الطلب لسه ملوش مندوب. الدعم هيسندله مندوب ومفيش حاجة مطلوبة منك.',
      'pickup_code': 'كود الاستلام',
      'pickup_code_hint': 'اديه للمندوب وقت الاستلام',
      'return_code': 'كود الإرجاع',
      'return_code_hint': 'اديه للمندوب لما يرجّع الطلب وتستلمه',
      'cash_collect': 'تم تحصيل الكاش',
      'cash_due': 'كاش مستحق',
      'paid': 'مدفوع',
      'pending': 'بانتظار الدفع',
      'pickup': 'استلام',
      'delivery': 'توصيل',
      'order': 'طلب',
      'customer': 'العميل',
      'address': 'العنوان',
      'notes': 'ملاحظات',
      'total': 'الإجمالي',
      'subtotal': 'الأصناف',
      'delivery_fee': 'التوصيل',
      'service_fee': 'رسوم الخدمة',
      'tax': 'الضريبة',
      'offline_banner': 'مفيش اتصال بالنت دلوقتي. بنحاول تاني تلقائياً',
      'cap_banner': 'الباقة الأساسية وصلت حد {n} طلب الشهر ده. الطلبات شغالة عادي ومفيش حاجة اتوقفت، بس لازم تنقل لباقة مدفوعة — كلّم الدعم.',
      'load_failed': 'مقدرناش نحمّل الطلبات. اتأكد من النت وجرب تاني',
      'discount': 'الخصم',
      'qty': 'الكمية',
      'save': 'حفظ',
      'saved': 'اتحفظ',
      'closed_day': 'مغلق',
      'from': 'من',
      'to': 'إلى',
      'subscription': 'الاشتراك',
      'billing': 'الحسابات',
      'invoices': 'الفواتير',
      'no_invoices': 'مفيش حركات على الحساب لسه',
      'invoice_no_activity': 'مفيش حركات الشهر ده',
      'invoice_month_total': 'إجمالي الشهر',
      'due_total': 'المستحق الكلي',
      'due_month': 'مستحق الشهر ده',
      'delivered_month': 'طلبات اتسلمت الشهر ده',
      'owe_sahaba': 'عليك لسحابة',
      'sahaba_owes': 'ليك عند سحابة',
      'settled': 'الحساب متصفي',
      'month_net': 'صافي الشهر ده',
      'bd_fees': 'رسوم سحابة',
      'bd_commission': 'عمولة',
      'bd_fixed': 'رسم ثابت على كل طلب',
      'bd_overcap': 'رسوم تجاوز سقف الطلبات',
      'bd_sub': 'اشتراك',
      'bd_topup': 'تكملة الحد الأدنى الشهري',
      'bd_adjust': 'تعديلات',
      'bd_settle': 'تسويات',
      'bd_gateway': 'رسوم الدفع الإلكتروني',
      'bd_online': 'أكل مدفوع أونلاين لسحابة',
      'bd_discount': 'خصم ممول من سحابة',
      'bd_other': 'تعديلات وتسويات',
      'cap_usage': 'استهلاك سقف الطلبات',
      'egp': 'ج.م',
      'plan': 'الباقة',
      'status': 'الحالة',
      'sub_start': 'بداية الاشتراك',
      'sub_end': 'تاريخ الانتهاء',
      'sub_duration': 'مدة الاشتراك',
      'days_left': 'الأيام المتبقية',
      'day_unit': 'يوم',
      'active': 'ساري',
      'expired': 'منتهي',
      'cancelled': 'ملغي',
      'no_sub': 'مفيش اشتراك مسجل',
      'notif_perm': 'تفعيل الإشعارات',
      'notif_perm_sub': 'اسمح بالإشعارات عشان توصلك الطلبات بصوت',
      'battery': 'استثناء توفير البطارية',
      'battery_sub': 'مهم عشان الإشعار يوصل والتطبيق مقفول',
      'language': 'اللغة',
      'logout': 'تسجيل الخروج',
      'logout_sure': 'متأكد إنك عايز تسجل الخروج؟',
      'retry': 'حاول تاني',
      'error': 'حصل خطأ في الاتصال',
      'items_empty': 'مفيش أصناف',
      'available': 'متاح',
      'st_new': 'جديد',
      'st_confirmed': 'مؤكد',
      'st_preparing': 'قيد التحضير',
      'st_ready': 'جاهز',
      'st_out_for_delivery': 'خرج للتوصيل',
      'st_delivered': 'تم التسليم',
      'st_cancelled': 'ملغي',
      'payment': 'الدفع',
      'method_cash': 'كاش عند الاستلام',
      'method_cash_pickup': 'كاش عند الاستلام من المتجر',
      'method_card': 'كارت',
      'method_wallet': 'محفظة',
      'time': 'الوقت',
      'session_expired': 'انتهت الجلسة، فعّل التطبيق من جديد',
      'back': 'رجوع',
      'confirm_cancel': 'تأكيد الإلغاء',
      'push_status_title': 'حالة تسجيل الإشعارات',
      'push_status_none': 'لسه ما اتسجلش',
      'push_diag_title': 'تشخيص الإشعارات',
      'app_update': 'تحديث التطبيق',
      'app_update_sub': 'اتحقق لو فيه نسخة أحدث',
      'notif_blocked': 'الإشعارات مقفولة للتطبيق من إعدادات الموبايل. فعّلها عشان الإنذار يشتغل.',
      'open_settings': 'افتح إعدادات الإشعارات',
      'alarm_test': 'تجربة صوت الإنذار',
      'alarm_test_sub': 'بيشغل الإنذار محليًا من غير ما يوصل طلب',
      'alarm_test_title': 'طلب جديد #تجربة',
      'new_order_title': 'طلب جديد 🔔',
      'alarm_test_body': 'الإنذار بيفضل يرن لحد ما تفتح الطلب',
      'setup_alerts_title': 'تنبيهات الطلبات',
      'setup_alerts_body': 'عشان الإنذار يرن بصوت عالي حتى والموبايل مقفول، في 3 خطوات في الإعدادات: الإشعارات، شاشة التنبيه فوق القفل، واستثناء التطبيق من توفير البطارية. مفيش حاجة هتتفعل غير لما إنت تضغط عليها وتوافق.',
      'setup_now': 'افتح الإعدادات',
      'fullscreen': 'شاشة التنبيه فوق القفل',
      'fullscreen_sub': 'عشان الطلب الجديد يظهر على الشاشة حتى والموبايل مقفول',
      'later': 'لاحقًا',
      'block_phone': 'حظر الرقم',
      'unblock_phone': 'فك الحظر',
      'block_confirm': 'الرقم ده مش هيقدر يطلب من متجرك تاني. تقدر تفك الحظر في أي وقت.',
      'blocked_done': 'الرقم اتحظر',
      'unblocked_done': 'الحظر اتفك',
      'blocked_list': 'الأرقام المحظورة',
      'blocked_empty': 'مفيش أرقام محظورة',
      'checking': 'بنتأكد…',
    },
    'en': {
      'err_generic_pull': 'Something went wrong, pull to refresh',
      'activate_wrong_app': 'This code is for the merchant app — use the reception code.',
      'app_name': 'Store Order Reception',
      'activate_title': 'Activate app',
      'activate_hint': 'Enter reception code',
      'activate_btn': 'Activate',
      'activate_bad': 'Wrong code, check and try again',
      'app_outdated': 'This app version is out of date, reload the page and try again',
      'store_deactivated': 'This store is deactivated and cannot receive orders. Contact support.',
      'orders': 'Orders',
      'items': 'Items',
      'hours': 'Hours',
      'settings': 'Settings',
      'tab_new': 'New',
      'tab_active': 'In progress',
      'tab_last': 'Ready/Out',
      'tab_done': 'Finished',
      'no_orders': 'No orders here',
      'confirm': 'Confirm order',
      'start_prep': 'Start preparing',
      'ready': 'Order ready',
      'out_delivery': 'Out for delivery',
      'delivered': 'Delivered',
      'cancel': 'Cancel order',
      'cancel_reason': 'Cancellation reason',
      'cancelled_by_customer': 'Cancelled by the customer',
      'courier': 'Courier',
      'needs_courier': 'This order has no courier yet. Support will assign one, nothing is needed from you.',
      'pickup_code': 'Pickup code',
      'pickup_code_hint': 'Give it to the courier at pickup',
      'return_code': 'Return code',
      'return_code_hint': 'Give it to the courier when he returns the order and you receive it',
      'cash_collect': 'Cash collected',
      'cash_due': 'Cash due',
      'paid': 'Paid',
      'pending': 'Pending payment',
      'pickup': 'Pickup',
      'delivery': 'Delivery',
      'order': 'Order',
      'customer': 'Customer',
      'address': 'Address',
      'notes': 'Notes',
      'total': 'Total',
      'subtotal': 'Items',
      'delivery_fee': 'Delivery',
      'service_fee': 'Service fee',
      'tax': 'Tax',
      'offline_banner': 'No internet right now. Retrying automatically',
      'cap_banner': 'Your free trial reached its {n}-order monthly limit. Orders keep coming in and nothing is stopped, but you need to move to a paid plan — contact support.',
      'load_failed': 'Could not load orders. Check your connection and try again',
      'discount': 'Discount',
      'qty': 'Qty',
      'save': 'Save',
      'saved': 'Saved',
      'closed_day': 'Closed',
      'from': 'From',
      'to': 'To',
      'subscription': 'Subscription',
      'billing': 'Billing',
      'invoices': 'Invoices',
      'no_invoices': 'No billing entries yet',
      'invoice_no_activity': 'No entries this month',
      'invoice_month_total': 'Month total',
      'due_total': 'Total due',
      'due_month': 'Due this month',
      'delivered_month': 'Orders delivered this month',
      'owe_sahaba': 'You owe Sahaba',
      'sahaba_owes': 'Owed to you by Sahaba',
      'settled': 'Account settled',
      'month_net': 'This month net',
      'bd_fees': 'Sahaba fees',
      'bd_commission': 'Commission',
      'bd_fixed': 'Fixed fee per order',
      'bd_overcap': 'Over-cap order fees',
      'bd_sub': 'Subscription',
      'bd_topup': 'Monthly minimum top-up',
      'bd_adjust': 'Adjustments',
      'bd_settle': 'Settlements',
      'bd_gateway': 'Online payment fees',
      'bd_online': 'Food paid online to Sahaba',
      'bd_discount': 'Sahaba-funded discount',
      'bd_other': 'Adjustments and settlements',
      'cap_usage': 'Order cap usage',
      'egp': 'EGP',
      'plan': 'Plan',
      'status': 'Status',
      'sub_start': 'Started',
      'sub_end': 'Ends at',
      'sub_duration': 'Duration',
      'days_left': 'Days left',
      'day_unit': 'days',
      'active': 'Active',
      'expired': 'Expired',
      'cancelled': 'Cancelled',
      'no_sub': 'No subscription on record',
      'notif_perm': 'Enable notifications',
      'notif_perm_sub': 'Allow notifications so orders arrive with sound',
      'battery': 'Battery optimization exemption',
      'battery_sub': 'Needed so alerts arrive while the app is closed',
      'language': 'Language',
      'logout': 'Log out',
      'logout_sure': 'Are you sure you want to log out?',
      'retry': 'Retry',
      'error': 'Connection error',
      'items_empty': 'No items',
      'available': 'Available',
      'st_new': 'New',
      'st_confirmed': 'Confirmed',
      'st_preparing': 'Preparing',
      'st_ready': 'Ready',
      'st_out_for_delivery': 'Out for delivery',
      'st_delivered': 'Delivered',
      'st_cancelled': 'Cancelled',
      'payment': 'Payment',
      'method_cash': 'Cash on delivery',
      'method_cash_pickup': 'Cash on pickup at the store',
      'method_card': 'Card',
      'method_wallet': 'Wallet',
      'time': 'Time',
      'session_expired': 'Session expired, activate the app again',
      'back': 'Back',
      'confirm_cancel': 'Confirm cancellation',
      'push_status_title': 'Push registration status',
      'push_status_none': 'Not registered yet',
      'push_diag_title': 'Push diagnostics',
      'app_update': 'App update',
      'app_update_sub': 'Check for a newer version',
      'notif_blocked': 'Notifications are blocked for this app in the phone settings. Enable them so the alarm works.',
      'open_settings': 'Open notification settings',
      'alarm_test': 'Test alarm sound',
      'alarm_test_sub': 'Plays the alarm locally without an order',
      'alarm_test_title': 'Test order #demo',
      'new_order_title': 'New order 🔔',
      'alarm_test_body': 'The alarm keeps ringing until the order is opened',
      'setup_alerts_title': 'Order alerts',
      'setup_alerts_body': 'To make the alarm ring loudly even with the phone locked, there are 3 steps in Settings: notifications, alert screen over the lock screen, and battery exemption. Nothing is turned on until you tap it and agree.',
      'setup_now': 'Open settings',
      'fullscreen': 'Alert screen over the lock screen',
      'fullscreen_sub': 'So a new order shows on screen even when the phone is locked',
      'later': 'Later',
      'block_phone': 'Block number',
      'unblock_phone': 'Unblock',
      'block_confirm': 'This number will no longer be able to order from your store. You can unblock it anytime.',
      'blocked_done': 'Number blocked',
      'unblocked_done': 'Number unblocked',
      'blocked_list': 'Blocked numbers',
      'blocked_empty': 'No blocked numbers',
      'checking': 'Checking…',
    },
  };
  static String s(String k) => _m[lang]?[k] ?? k;

  // One place that turns any failure into a short, clear message. Raw
  // exception text never reaches the screen.
  static String errOf(Object? e) {
    final ar = lang == 'ar';
    final type = e.runtimeType.toString();
    final text = e.toString();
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
