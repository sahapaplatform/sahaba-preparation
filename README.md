# apps/restaurant

تطبيق استقبال الطلبات (Flutter / Android)

## الشاشات
1. تفعيل بالكود (`POST /app/activate`)
2. الطلبات: جديد / قيد التنفيذ / جاهز-في الطريق / منتهي، مع تغيير الحالة وإلغاء بسبب وتعليم "تم تحصيل الكاش"
3. تشغيل/إيقاف الأصناف (`PATCH /app/items/:id`)
4. مواعيد الشغل (`GET/PUT /app/hours`) + شاشة الإعدادات وفيها الاشتراك (`GET /app/subscription`: الباقة، البداية، تاريخ الانتهاء، المدة، الأيام المتبقية)

## الإشعارات
- FCM (مشروع menue-df707، تطبيق app.menue.restaurant، google-services.json في android/app/).
- قناة `orders_alarm` بصوت عالي (res/raw/order_alarm.mp3) وأولوية قصوى، والباك إند يبعت notification+data بأولوية HIGH على نفس القناة — يعني الصوت يشتغل والتطبيق مقفول والشاشة طافية.
- في الإعدادات زرار لاستثناء توفير البطارية (مهم عشان الإشعار يوصل دايمًا) وزرار إذن الإشعارات.
- `lib/main.dart` فيه تسجيل FCM token على `POST /app/push-token`.

## البناء
```
flutter pub get
flutter build apk --release   # build/app/outputs/flutter-apk/app-release.apk
```
التوقيع الحالي debug (كافي للتوزيع اليدوي عبر درايف). قبل Google Play: signing config حقيقي.

## الحالة
اتبنى واتجرب ضد الباك إند المنشور (تفعيل، طلبات، حالات، أصناف، مواعيد، اشتراك). اختبار الإشعار الصوتي الحقيقي يحتاج جهاز فعلي.
