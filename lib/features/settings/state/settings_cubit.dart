import 'dart:async';
import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/i18n.dart';
import '../../../core/di/locator.dart';
import '../../../core/network/api_error.dart';
import '../../../core/services/session.dart';
import '../domain/settings_repo.dart';

// ===================== settings / subscription =====================
// كارت الاشتراك وكارت الحسابات: التحميل، الاشتراك، الفاتورة، وحالة «الأدمن قفل
// كارت الحسابات». الفحص الدورى للفاتورة (كل ٨ ثوانى) جوه الكيوبت.

class SettingsState extends Equatable {
  const SettingsState({
    this.sub,
    this.bill,
    this.loading = true,
    this.accountsHidden = false,
    this.subHidden = false,
    this.subFailed = false,
    this.subError,
    this.tilesTick = 0,
  });

  final Map<String, dynamic>? sub;
  final Map<String, dynamic>? bill;
  final bool loading;

  /// الأدمن قفل كارت الحسابات: مفيش كارت اشتراك ولا حسابات.
  final bool accountsHidden;

  /// المتجر متوقف له كارت الاشتراك (STORE_SUBSCRIPTION_HIDDEN): الكارت يختفى
  /// زى كارت الحسابات، وميقولش «مفيش اشتراك».
  final bool subHidden;

  /// نداء الاشتراك نفسه فشل (شبكة / 401 / 403 / 500 / timeout): الشاشة تقول
  /// «مقدرناش نجيب البيانات» وتدّى «حاول تانى». «مفيش اشتراك» للحالة الوحيدة
  /// اللى الرد فيها نجح والاشتراك جوه null.
  final bool subFailed;

  /// نص الفشل المعروض (من T.errOf)، أو null لو مفيش فشل.
  final String? subError;

  /// بيزيد لما تيل الإشعارات يطلب يتحدّث فى مكانه (بعد إعادة تسجيل التوكن).
  final int tilesTick;

  SettingsState copyWith({
    Map<String, dynamic>? sub,
    bool clearSub = false,
    Map<String, dynamic>? bill,
    bool clearBill = false,
    bool? loading,
    bool? accountsHidden,
    bool? subHidden,
    bool? subFailed,
    String? subError,
    bool clearSubError = false,
    int? tilesTick,
  }) =>
      SettingsState(
        sub: clearSub ? null : (sub ?? this.sub),
        bill: clearBill ? null : (bill ?? this.bill),
        loading: loading ?? this.loading,
        accountsHidden: accountsHidden ?? this.accountsHidden,
        subHidden: subHidden ?? this.subHidden,
        subFailed: subFailed ?? this.subFailed,
        subError: clearSubError ? null : (subError ?? this.subError),
        tilesTick: tilesTick ?? this.tilesTick,
      );

  @override
  List<Object?> get props =>
      [sub, bill, loading, accountsHidden, subHidden, subFailed, subError, tilesTick];
}

class SettingsCubit extends Cubit<SettingsState> {
  SettingsCubit({SettingsRepo? repo})
      : _repo = repo ?? settingsRepo(),
        super(const SettingsState()) {
    load();
    // Keep the billing card in sync with the admin panel while this screen is
    // open: flipping "hide accounts card" there applies here within seconds,
    // no app restart needed.
    _billPoll = Timer.periodic(const Duration(seconds: 8), (_) => _refreshBill());
  }

  final SettingsRepo _repo;
  Timer? _billPoll;

  Future<void> _refreshBill() async {
    try {
      final nb = await _repo.billing();
      if (isClosed) return;
      if (state.accountsHidden) {
        // الأدمن رجّع الكارت: نحمّل الاشتراك تاني
        emit(state.copyWith(accountsHidden: false));
        load();
      } else if (jsonEncode(nb) != jsonEncode(state.bill)) {
        emit(state.copyWith(bill: nb));
      }
    } catch (e) {
      // الأدمن قفل كارت الحسابات للمتجر: الكارت يختفي على طول، مش يستنى إعادة تشغيل
      if (e is ApiError &&
          e.code == 'STORE_ACCOUNTS_HIDDEN' &&
          !isClosed &&
          (state.bill != null || !state.accountsHidden)) {
        emit(state.copyWith(clearBill: true, accountsHidden: true));
      }
    }
  }

  Future<void> load() async {
    try {
      final sub = await _repo.subscription();
      if (isClosed) return;
      emit(state.copyWith(
        sub: sub,
        clearSub: sub == null,
        loading: false,
        subHidden: false,
        subFailed: false,
        clearSubError: true,
      ));
    } catch (e) {
      if (isClosed) return;
      // المتجر متوقف له كارت الاشتراك: الكارت يختفى زى كارت الحسابات، وميقولش
      // «مفيش اشتراك» لأن الاشتراك موجود والسيرفر هو اللى رفض يعرضه.
      final hidden = e is ApiError && e.code == 'STORE_SUBSCRIPTION_HIDDEN';
      emit(state.copyWith(
        loading: false,
        subHidden: hidden,
        subFailed: !hidden,
        subError: hidden ? null : _subErrorText(e),
        clearSubError: hidden,
        accountsHidden:
            e is ApiError && e.code == 'STORE_ACCOUNTS_HIDDEN' ? true : null,
      ));
    }
    try {
      final b = await _repo.billing();
      if (isClosed) return;
      emit(state.copyWith(bill: b));
    } catch (_) {}
  }

  /// «حاول تانى» بعد فشل نداء الاشتراك: نفس التحميل من الأول.
  Future<void> retry() {
    emit(state.copyWith(loading: true, subFailed: false, clearSubError: true));
    return load();
  }

  /// نص الفشل: T.errOf لو عندها سبب محدد (شبكة / جلسة / طلبات كتير)، وإلا
  /// رسالة الاشتراك نفسها. النص العام «حصل خطأ في الاتصال» مش بيقول للمتجر
  /// إيه اللى فشل، فالاشتراك ليه رسالته.
  String _subErrorText(Object e) {
    final m = T.errOf(e);
    return m == T.s('error') ? T.s('sub_load_failed') : m;
  }

  /// خروج المتجر من الجهاز ده (يفك الإشعارات ويمسح التوكن ويفتح التفعيل).
  Future<void> logout() => logoutLocal();

  /// تيل الإشعارات بيرجّع القيمة اللى اتسجلت: نحدّث الشاشة فى مكانها.
  void refreshTiles() => emit(state.copyWith(tilesTick: state.tilesTick + 1));

  @override
  Future<void> close() {
    _billPoll?.cancel();
    return super.close();
  }
}
