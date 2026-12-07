import '../../../core/network/api.dart';

/// الواجهة اللى شاشة الأصناف بتكلّم بيها الـAPI.
abstract class ItemsRepo {
  Future<List<dynamic>> items();

  Future<void> setAvailable(dynamic id, bool value);

  Future<void> setOptionActive(dynamic id, bool value);
}

/// التنفيذ الحقيقى فوق `Api.call`.
class ApiItemsRepo implements ItemsRepo {
  const ApiItemsRepo();

  @override
  Future<List<dynamic>> items() async {
    final j = await Api.call('GET', 'app/items');
    return (j['items'] as List?) ?? const [];
  }

  @override
  Future<void> setAvailable(dynamic id, bool value) async {
    await Api.call('PATCH', 'app/items/$id', body: {'is_available': value});
  }

  @override
  Future<void> setOptionActive(dynamic id, bool value) async {
    await Api.call('PATCH', 'app/modifier-options/$id',
        body: {'is_active': value});
  }
}
