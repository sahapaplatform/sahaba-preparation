class ApiError implements Exception {
  final String code;

  /// كود HTTP لما السيرفر رد فعلًا. null معناها إن الرد عمره ما وصل.
  final int? status;

  ApiError(this.code, {this.status});

  @override
  String toString() => code;
}

/// تصنيف فشل أي نداء: الشبكة وقعت، ولا السيرفر رد بخطأ.
///
/// الرسالة اللي الموظف بيشوفها عربية وبسيطة ومبنية على [offline]، والتفاصيل
/// التقنية في [detail] بتتعرض في سطر صغير باهت تحتها — الموظف مش مسؤول يشخّص.
class ApiFailure {
  const ApiFailure({required this.offline, this.status, this.code});

  /// مفيش وصول للسيرفر خالص (نت مقطوع أو مهلة). مش نفس «السيرفر بيرجع خطأ».
  final bool offline;

  /// كود HTTP لو السيرفر رد.
  final int? status;

  /// كود الخطأ اللي السيرفر رجّعه في جسم الرد.
  final String? code;

  /// سطر التشخيص القصير: «500 · INTERNAL» أو «404». null لو مفيش تفاصيل.
  String? get detail {
    if (offline) return null;
    final c = (code == null || code!.isEmpty || code == 'ERROR') ? null : code;
    final s = status;
    if (s == null) return c;
    return c == null ? '$s' : '$s · $c';
  }

  /// أي استثناء خارج من Api.call بيتحوّل هنا. أي حاجة مش ApiError معناها إن
  /// الرد عمره ما وصل: مهلة، اتصال اتقطع، أو DNS.
  static ApiFailure from(Object e) => e is ApiError
      ? ApiFailure(offline: false, status: e.status, code: e.code)
      : const ApiFailure(offline: true);

  @override
  bool operator ==(Object other) =>
      other is ApiFailure &&
      other.offline == offline &&
      other.status == status &&
      other.code == code;

  @override
  int get hashCode => Object.hash(offline, status, code);

  @override
  String toString() => 'ApiFailure(offline: $offline, ${detail ?? '-'})';
}
