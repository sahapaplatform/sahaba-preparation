import 'package:shared_preferences/shared_preferences.dart';

import '../network/api.dart';
import './push.dart';

// ===================== session =====================
// خروج المتجر من الجهاز: يفك تسجيل الإشعارات، ينضّف التفضيلات، ويمسح التوكن
// والكاش من التخزين الآمن، وبعدها بيفتح شاشة التفعيل (Api.forceLogout).
Future<void> logoutLocal() async {
  await unregisterPushToken();
  final prefs = await SharedPreferences.getInstance();
  await prefs.clear();
  await Api.forceLogout(notify: false);
}
