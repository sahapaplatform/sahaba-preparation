import '../../../core/network/api.dart';

/// الواجهة اللى شاشة الإعدادات بتكلّم بيها الـAPI.
abstract class SettingsRepo {
  /// الاشتراك الحالى، أو null لو مفيش اشتراك.
  Future<Map<String, dynamic>?> subscription();

  Future<Map<String, dynamic>> billing();
}

/// التنفيذ الحقيقى فوق `Api.call`.
class ApiSettingsRepo implements SettingsRepo {
  const ApiSettingsRepo();

  @override
  Future<Map<String, dynamic>?> subscription() async {
    final j = await Api.call('GET', 'app/subscription');
    final sub = j['subscription'];
    return sub is Map ? Map<String, dynamic>.from(sub) : null;
  }

  @override
  Future<Map<String, dynamic>> billing() async =>
      Map<String, dynamic>.from(await Api.call('GET', 'app/billing') as Map);
}
