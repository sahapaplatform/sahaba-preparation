// «مفيش نت» ≠ «السيرفر بيرجع خطأ»: التصنيف والرسالة وسطر التشخيص.
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:restaurant/core/constants/i18n.dart';
import 'package:restaurant/core/network/api_error.dart';
import 'package:restaurant/core/widgets/error_views.dart';
import 'package:restaurant/features/items/domain/items_repo.dart';
import 'package:restaurant/features/items/state/items_cubit.dart';

class _ItemsDown implements ItemsRepo {
  _ItemsDown(this.error);

  final Object error;

  @override
  Future<List<dynamic>> items() async => throw error;

  @override
  Future<void> setAvailable(dynamic id, bool value) async {}

  @override
  Future<void> setOptionActive(dynamic id, bool value) async {}
}

Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  setUp(() => T.lang = 'ar');
  tearDown(() => T.lang = 'ar');

  group('تصنيف الفشل', () {
    test('السيرفر رد 500: مش مشكلة شبكة، والتفاصيل كود HTTP وكود الخطأ', () {
      final f = ApiFailure.from(ApiError('INTERNAL', status: 500));
      expect(f.offline, isFalse);
      expect(f.detail, '500 · INTERNAL');
    });

    test('404 مع كود الخطأ', () {
      expect(ApiFailure.from(ApiError('NOT_FOUND', status: 404)).detail,
          '404 · NOT_FOUND');
    });

    test('رد 500 من غير كود خطأ: يبان كود HTTP بس', () {
      expect(ApiFailure.from(ApiError('ERROR', status: 500)).detail, '500');
    });

    test('مهلة أو نت مقطوع: شبكة، ومفيش تفاصيل تقنية', () {
      final f = ApiFailure.from(TimeoutException('slow'));
      expect(f.offline, isTrue);
      expect(f.detail, isNull);
    });
  });

  testWidgets('فشل السيرفر: الرسالة بتقول سيرفر، والتفاصيل في سطر صغير تحتها',
      (tester) async {
    await tester.pumpWidget(_wrap(LoadFailedView(
        onRetry: () {},
        failure:
            const ApiFailure(offline: false, status: 500, code: 'INTERNAL'))));
    expect(find.text(T.s('server_error')), findsOneWidget);
    expect(find.text('500 · INTERNAL'), findsOneWidget);
    expect(find.text(T.s('load_failed')), findsNothing);
    expect(find.text(T.s('retry')), findsOneWidget);
  });

  testWidgets('فشل الشبكة: الرسالة القديمة، ومفيش سطر تقني', (tester) async {
    await tester.pumpWidget(_wrap(LoadFailedView(
        onRetry: () {}, failure: const ApiFailure(offline: true))));
    expect(find.text(T.s('load_failed')), findsOneWidget);
    expect(find.textContaining('·'), findsNothing);
  });

  testWidgets('رسالة الشاشة بتفضل للشبكة بس، والسيرفر ليه رسالته', (tester) async {
    await tester.pumpWidget(_wrap(LoadFailedView(
        onRetry: () {},
        failure: const ApiFailure(offline: true),
        message: T.s('blocked_load_failed'))));
    expect(find.text(T.s('blocked_load_failed')), findsOneWidget);

    await tester.pumpWidget(_wrap(LoadFailedView(
        onRetry: () {},
        failure: const ApiFailure(offline: false, status: 503),
        message: T.s('blocked_load_failed'))));
    expect(find.text(T.s('server_error')), findsOneWidget);
    expect(find.text('503'), findsOneWidget);
  });

  testWidgets('البانر بيفرّق بين السيرفر والشبكة', (tester) async {
    await tester.pumpWidget(_wrap(const ErrorBanner(
        failure: ApiFailure(offline: false, status: 500, code: 'INTERNAL'))));
    expect(find.text(T.s('server_error_banner')), findsOneWidget);
    expect(find.text('500 · INTERNAL'), findsOneWidget);

    await tester.pumpWidget(
        _wrap(const ErrorBanner(failure: ApiFailure(offline: true))));
    expect(find.text(T.s('offline_banner')), findsOneWidget);
    expect(find.text(T.s('server_error_banner')), findsNothing);
  });

  test('T.errOf بتفرّق بين فشل السيرفر وفشل الشبكة', () {
    expect(T.errOf(ApiError('INTERNAL', status: 500)), T.s('server_error'));
    expect(T.errOf(TimeoutException('slow')), isNot(T.s('server_error')));
  });

  test('أي كود من السيرفر بيطلع رسالة مفهومة، مش «حصل خطأ في الاتصال»', () {
    // كود معروف من set_order_status (المتجر بيحاول ينقل أوردر سحابة)
    final moved = T.errOf(ApiError('INVALID_STATUS_TRANSITION', status: 409));
    expect(moved, isNot(T.s('error')));
    // كود التفعيل الغلط ليه رسالته
    expect(T.errOf(ApiError('INVALID_CODE', status: 400)), T.s('activate_bad'));
    // كود مش معروف بيرجع الرسالة العامة (الشاشات بتستبدلها برسالتها)
    expect(T.errOf(ApiError('SOME_FUTURE_CODE', status: 409)), T.s('error'));
  });

  test('كيوبت الأصناف بيحفظ سبب الفشل', () async {
    final c = ItemsCubit(repo: _ItemsDown(ApiError('INTERNAL', status: 500)));
    await Future<void>.delayed(Duration.zero);
    expect(c.state.failed, isTrue);
    expect(c.state.failure?.offline, isFalse);
    expect(c.state.failure?.detail, '500 · INTERNAL');
    await c.close();
  });
}
