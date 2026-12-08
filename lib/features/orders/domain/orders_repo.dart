import '../../../core/network/api.dart';

/// الواجهة اللى شاشة الطلبات بتكلّم بيها الـAPI.
abstract class OrdersRepo {
  /// الطلبات؛ لو [since] موجود بيجيب اللى اتغيّر بس من الوقت ده.
  ///
  /// [sinceId] بيكمّل المرشّح: السيرفر بيرجّع `next_since` + `next_id` (آخر صف فى الدفعة)،
  /// وبيرجّع الصفوف اللى بعدهم بالظبط. من غير `sinceId` المقارنة على الوقت بس، فأى صف فى
  /// نفس اللحظة بيرجع تانى. الاتنين null = تحميل كامل.
  Future<Map<String, dynamic>> orders({DateTime? since, String? sinceId});

  /// بيانات الباقة للبانر — منفصلة عشان فشلها ميعطّلش الطلبات.
  Future<Map<String, dynamic>> subscription();

  Future<void> collectCash(String id);

  /// [pickupCode] إلزامي على السيرفر لما الحالة delivered وده طلب استلام.
  Future<void> setStatus(String id, String status,
      {String? reason, String? pickupCode});

  /// التوكن الحالى (التحديث اللحظى بيحتاجه).
  String? get token;
}

/// التنفيذ الحقيقى فوق `Api.call`.
class ApiOrdersRepo implements OrdersRepo {
  const ApiOrdersRepo();

  @override
  Future<Map<String, dynamic>> orders({DateTime? since, String? sinceId}) async {
    final path = since == null
        ? 'app/orders?limit=200'
        : 'app/orders?limit=200&since=${Uri.encodeQueryComponent(since.toUtc().toIso8601String())}'
            '${sinceId == null ? '' : '&since_id=${Uri.encodeQueryComponent(sinceId)}'}';
    return Map<String, dynamic>.from(await Api.call('GET', path) as Map);
  }

  @override
  Future<Map<String, dynamic>> subscription() async =>
      Map<String, dynamic>.from(
          await Api.call('GET', 'app/subscription') as Map);

  @override
  Future<void> collectCash(String id) async {
    await Api.call('PATCH', 'app/orders/$id/cash-collected');
  }

  @override
  Future<void> setStatus(String id, String status,
      {String? reason, String? pickupCode}) async {
    await Api.call('PATCH', 'app/orders/$id/status', body: {
      'status': status,
      'reason': ?reason,
      'pickup_code': ?pickupCode,
    });
  }

  @override
  String? get token => Api.token;
}
