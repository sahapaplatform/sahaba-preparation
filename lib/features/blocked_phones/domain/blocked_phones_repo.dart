import '../../../core/models/blocked_phone.dart';
import '../../../core/network/api.dart';

/// الواجهة اللى شاشة الأرقام المحظورة وزرار الحظر بيتكلموا بيها مع الـAPI.
abstract class BlockedPhonesRepo {
  Future<List<BlockedPhone>> list();

  Future<void> remove(String id);

  /// بيحظر الرقم ويرجّع الـid بتاعه لو السيرفر رجّعه.
  Future<String?> add(String phone);
}

/// التنفيذ الحقيقى فوق `Api.call`.
class ApiBlockedPhonesRepo implements BlockedPhonesRepo {
  const ApiBlockedPhonesRepo();

  @override
  Future<List<BlockedPhone>> list() async {
    final j = await Api.call('GET', 'app/blocked-phones');
    return ((j['items'] as List?) ?? const [])
        .map((e) => BlockedPhone.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  @override
  Future<void> remove(String id) async {
    await Api.call('DELETE', 'app/blocked-phones/$id');
  }

  @override
  Future<String?> add(String phone) async {
    final j = await Api.call('POST', 'app/blocked-phones', body: {'phone': phone});
    final item = j['item'];
    return item is Map ? '${item['id']}' : null;
  }
}
