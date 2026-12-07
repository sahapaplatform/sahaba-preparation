import '../../../core/network/api.dart';

/// الواجهة اللى شاشة التفعيل بتكلّم بيها الـAPI.
abstract class ActivateRepo {
  /// بيفعّل التطبيق بكود المتجر ويرجّع رد السيرفر (التوكن واسم المتجر).
  Future<Map<String, dynamic>> activate(String code);
}

/// التنفيذ الحقيقى فوق `Api.call`، وبيحفظ التوكن بعد نجاح النداء.
class ApiActivateRepo implements ActivateRepo {
  const ApiActivateRepo();

  @override
  Future<Map<String, dynamic>> activate(String code) async {
    final j = await Api.call('POST', 'app/activate',
        body: {'code': code, 'app': 'reception'}, auth: false);
    Api.token = j['token'];
    return Map<String, dynamic>.from(j as Map);
  }
}
