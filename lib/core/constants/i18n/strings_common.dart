// نصوص النصوص العامة (أخطاء، أزرار، أيام، لغة) — عربى وإنجليزى جنب بعض، والمفاتيح زى ما هى عشان T.s ميتغيرش.

const Map<String, String> kArCommon = {
  'err_generic_pull': 'حصلت مشكلة بسيطة، اسحب الشاشة للتحديث',
  'app_name': 'استقبال طلبات المتجر',
  'app_outdated': 'نسخة التطبيق قديمة، حدّث الصفحة وحاول تاني',
  'store_deactivated': 'المتجر موقوف حاليًا عن العمل، مش هيستقبل طلبات. كلم الدعم.',
  'offline_banner': 'مفيش اتصال بالنت دلوقتي. بنحاول تاني تلقائياً',
  'server_error': 'السيرفر بيرجع خطأ دلوقتي. جرب تاني بعد شوية',
  'server_error_banner': 'السيرفر بيرجع خطأ دلوقتي. بنحاول تاني تلقائياً',
  'cap_banner': 'الباقة الأساسية وصلت حد {n} طلب الشهر ده. الطلبات شغالة عادي ومفيش حاجة اتوقفت، بس لازم تنقل لباقة مدفوعة — كلّم الدعم.',
  'load_failed': 'مقدرناش نحمّل الطلبات. اتأكد من النت وجرب تاني',
  'retry': 'حاول تاني',
  'request_rejected': 'مقدرناش ننفّذ الطلب ده، جرّب تاني أو كلّم الدعم',
  'error': 'حصل خطأ في الاتصال',
  'save': 'حفظ',
  'saved': 'اتحفظ',
  'back': 'رجوع',
  'later': 'لاحقًا',
  'egp': 'ج.م',
  'time': 'الوقت',
  'status': 'الحالة',
  'session_expired': 'انتهت الجلسة، فعّل التطبيق من جديد',
  'language': 'اللغة',
  'logout': 'تسجيل الخروج',
  'logout_sure': 'متأكد إنك عايز تسجل الخروج؟',
  'checking': 'بنتأكد…',
};

const Map<String, String> kEnCommon = {
  'err_generic_pull': 'Something went wrong, pull to refresh',
  'app_name': 'Store Order Reception',
  'app_outdated': 'This app version is out of date, reload the page and try again',
  'store_deactivated': 'This store is deactivated and cannot receive orders. Contact support.',
  'offline_banner': 'No internet right now. Retrying automatically',
  'server_error': 'The server is returning an error right now. Try again in a moment',
  'server_error_banner': 'The server is returning an error right now. Retrying automatically',
  'cap_banner': 'Your free trial reached its {n}-order monthly limit. Orders keep coming in and nothing is stopped, but you need to move to a paid plan — contact support.',
  'load_failed': 'Could not load orders. Check your connection and try again',
  'retry': 'Retry',
  'request_rejected': 'We could not complete that, try again or contact support',
  'error': 'Connection error',
  'save': 'Save',
  'saved': 'Saved',
  'back': 'Back',
  'later': 'Later',
  'egp': 'EGP',
  'time': 'Time',
  'status': 'Status',
  'session_expired': 'Session expired, activate the app again',
  'language': 'Language',
  'logout': 'Log out',
  'logout_sure': 'Are you sure you want to log out?',
  'checking': 'Checking…',
};

// نصوص ثابتة بتتعرض بلغتها الأصلية أو مش بتتبع T.s.
const kLangNameAr = 'العربية';
const kLangNameEn = 'English';
const kListSep = '، ';
const kEgpSuffix = 'ج';
const kDaysAr = ['الأحد', 'الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت'];
const kDaysEn = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
