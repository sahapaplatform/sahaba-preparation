import '../../../core/network/api.dart';

/// الواجهة اللى شاشة المواعيد بتكلّم بيها الـAPI.
abstract class HoursRepo {
  Future<List<dynamic>> hours();

  Future<void> save(List<dynamic> hours);
}

/// التنفيذ الحقيقى فوق `Api.call`.
class ApiHoursRepo implements HoursRepo {
  const ApiHoursRepo();

  @override
  Future<List<dynamic>> hours() async {
    final j = await Api.call('GET', 'app/hours');
    return (j['hours'] as List?) ?? const [];
  }

  @override
  Future<void> save(List<dynamic> hours) async {
    await Api.call('PUT', 'app/hours', body: {'hours': hours});
  }
}
