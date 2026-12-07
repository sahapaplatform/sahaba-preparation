import '../core/models/blocked_phone.dart';

/// آخر قائمة محظورين جاية من السيرفر. مشتركة بين كل شيتات الطلبات،
/// عشان صف «حظر الرقم» يظهر فورًا بدل ما يستنى أول طلب شبكة بارد.
class BlockedCache {
  static List<BlockedPhone>? items;
  static Future<void>? inflight;
  // حاولنا نجيب القائمة مرة على الأقل (نجحت أو فشلت). بعد المحاولة الأولى
  // الصف بيشتغل بالزرار على طول بدل ما يفضل على سطر «بنتأكد…».
  static bool tried = false;
}

/// Phone numbers this restaurant blocked from ordering, with an unblock button.
