class ApiError implements Exception {
  final String code;
  ApiError(this.code);
  @override
  String toString() => code;
}
