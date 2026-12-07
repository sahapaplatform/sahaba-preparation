import '../../../core/network/api.dart';

/// الواجهة اللى شاشة الإعدادات بتكلّم بيها الـAPI.
abstract class SettingsRepo {
  /// الاشتراك الحالى، أو null لو مفيش اشتراك.
  Future<Map<String, dynamic>?> subscription();

  /// حركات دفتر الحساب: الـapi بيرجّع صفحة (limit/offset) ومعاها
  /// entries_total / entries_has_more، عشان الشاشة تقول «معروض جزء» بدل ما تقصّ في السر.
  Future<Map<String, dynamic>> billing({int limit = 30, int offset = 0});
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
  Future<Map<String, dynamic>> billing({int limit = 30, int offset = 0}) async =>
      Map<String, dynamic>.from(
          await Api.call('GET', 'app/billing?limit=$limit&offset=$offset') as Map);
}
