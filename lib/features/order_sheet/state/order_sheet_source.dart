import 'package:flutter_bloc/flutter_bloc.dart';

import '../../orders/state/orders_cubit.dart';

// ===================== مصدر بيانات الشيت =====================
// الشيت محتاج من كيوبت الطلبات حاجتين: القائمة الحية (orders) والسجل اللى
// بيقول إن الطلب خرج من القائمة **لأنه اتلغى** مش لأنه خرج من التاب أو من
// نافذة التحميل. الواجهة الصغيرة دى بتخلى الشيت يتعمله تيست بكيوبت وهمى
// من غير شبكة ولا تايمرز.

abstract class OrderSheetSource implements BlocBase<OrdersState> {
  /// الطلب خرج من القائمة لأن حالته بقت ملغي/مسترد؟
  bool isGone(String id);
}
