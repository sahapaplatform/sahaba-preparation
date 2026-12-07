# هيكل تطبيق الاستقبال (`sahaba-preparation`)

القاعدة الوحيدة: **كل حاجة ليها مكان واحد بس**. عشان تضيف شاشة أو ميزة جديدة، بتحط الملف
فى مكانه من الجدول ده، ومش بتحتاج تلمس باقى الملفات.

## الشجرة

```
lib/
  main.dart                    نقطة البداية: إعداد الأخطاء، التحميل من التخزين، runApp
  app.dart                     SahabaApp (MaterialApp + الثيم + اللغة + أول شاشة)
  core/                        كل حاجة مشتركة بين أكتر من شاشة
    api.dart                   Api: كل نداءات السيرفر + التوكن + الـrefresh
    api_error.dart             ApiError (كود الخطأ اللى الشاشات بتترجمه)
    i18n.dart                  T.s + كل النصوص (عربى/إنجليزى) + ثوابت النصوص
    theme.dart                 barrel: بيصدّر الأربعة اللى تحت
    app_colors.dart            كل الألوان (kBrand, kInk, kMuted, ...) + statusColor
    app_theme.dart             buildAppTheme(): شكل التطبيق كله فى مكان واحد
    format.dart                money / fmtTime / cashLabel / stLabel (تنسيق مشترك)
    nav_key.dart               navKey: مفتاح الـnavigator العام
    secure_store.dart          التوكن والكاش فى التخزين الآمن
    realtime.dart              RealtimeFeed: التحديث اللحظى من السيرفر
    updater.dart               فحص التحديث + شاشة «تحديث جديد متاح»
    push.dart                  واجهة الإشعارات (بتختار web أو native)
    push_native.dart           FCM + إشعار محلى (أندرويد)
    push_web.dart              إنذار المتصفح (ويب)
    models/                    شكل البيانات: fromJson/toJson بدل الماب الخام
      blocked_phone.dart       BlockedPhone
    widgets/                   ودجت مشتركة بين أكتر من شاشة
      status_pill.dart         statusPill(): الحبة الملوّنة لحالة الطلب
      branded_app_bar.dart     brandedAppBar(): الهيدر الموحّد باللوجو
  screens/                     شاشة واحدة فى كل ملف، وكل ودجت فى ملفه
    splash_gate.dart           شاشة البداية (لوجو + تحميل)
    activate.dart              تفعيل المتجر بكود
    home.dart                  التاب الأساسى (طلبات/أصناف/مواعيد/إعدادات)
    orders.dart                شاشة الطلبات (بيصدّر order_card و order_sheet)
    order_card.dart            كارت الطلب فى القائمة
    order_sheet.dart           شيت تفاصيل الطلب + خطوات الحالة + الإلغاء
    items.dart                 الأصناف
    hours.dart                 مواعيد العمل
    settings.dart              الإعدادات (بيصدّر settings_native/web)
    settings_native.dart       تيلات الإشعارات والبطارية (أندرويد)
    settings_web.dart          نسخة الويب (فاضية)
    blocked_phones.dart        قائمة الأرقام المحظورة (بيصدّر التلاتة اللى تحت)
    blocked_cache.dart         BlockedCache: كاش مشترك للأرقام المحظورة
    block_phone_button.dart    زرار حظر/فك حظر الرقم فى شيت الطلب
```

## قواعد ثابتة

1. **النصوص** ممنوعة بره `core/i18n.dart`: إما مفتاح `T.s('key')` (عربى + إنجليزى فى
   المابين)، أو ثابت `k...` لو النص عربى فى اللغتين (زى نصوص الإشعارات).
2. **الألوان** ممنوعة بره `core/app_colors.dart`. أى لون جديد يتضاف هناك باسمه.
3. **الشكل العام** (ثيم، أزرار، كروت، حقول) فى `core/app_theme.dart` بس.
4. **الودجت المشتركة** فى `core/widgets/`، ولو الودجت بتاعة شاشة واحدة تفضل فى ملفها.
5. **موديلز** فى `core/models/`، والشاشات بتستقبل الموديل مش الماب الخام.
6. **مفيش `part`**: كل ملف مكتبة مستقلة بـimports بتاعتها.
7. الـ**barrels** (`theme.dart`, `orders.dart`, `blocked_phones.dart`, `main.dart`)
   بتخلّى الـimports القديمة شغالة، فأى ملف جديد بيستورد الملف المباشر اللى محتاجه.

## حاجات مقصودة (مش أخطاء)

- `core/api.dart` بيستورد `screens/activate.dart` عشان `forceLogout` يرجع لشاشة التفعيل.
  ده سلوك موجود من الأصل واتساب مكانه زى ما هو.
- `push_native.dart` و`push_web.dart` الاتنين بيعرّفوا نفس الأسماء (`setupPush`,
  `ringOrderAlarm`, ...) و`push.dart` هو اللى بيختار واحد منهم حسب المنصة.
