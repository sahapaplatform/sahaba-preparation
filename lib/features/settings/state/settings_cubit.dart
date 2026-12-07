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
    this.billFailed = false,
    this.billError,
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

  /// نداء الحسابات فشل: كارت الحسابات يقول «مقدرناش نجيب حسابك» وتدّى «حاول
  /// تانى». قبل كده كان الـcatch فاضي والكارت يختفى، فالمتجر يحسب حسابه متصفّي.
  final bool billFailed;

  /// نص فشل الحسابات المعروض (من T.errOf).
  final String? billError;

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
    bool? billFailed,
    String? billError,
    bool clearBillError = false,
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
        billFailed: billFailed ?? this.billFailed,
        billError: clearBillError ? null : (billError ?? this.billError),
        tilesTick: tilesTick ?? this.tilesTick,
      );

  @override
  List<Object?> get props => [
        sub,
        bill,
        loading,
        accountsHidden,
        subHidden,
        subFailed,
        subError,
        billFailed,
        billError,
        tilesTick,
      ];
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
      } else if (state.billFailed || jsonEncode(nb) != jsonEncode(state.bill)) {
        // النداء رجع: الكارت يرجع للحالة الطبيعية حتى لو الرقم ما اتغيرش.
        emit(state.copyWith(bill: nb, billFailed: false, clearBillError: true));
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
    await _loadBill();
  }

  /// صفحة حركات إضافية لشاشة «شوف الكل»: بتيجى من نفس `app/billing` بـoffset،
  /// ومبتلمسش الأرقام اللي فى الكارت (الكارت بيفضل على أحدث ٣٠ قيد).
  Future<(List<Map<String, dynamic>>, bool)> entriesPage(int offset) async {
    final b = await _repo.billing(limit: 100, offset: offset);
    final list = (b['entries'] as List?)?.cast<Map>() ?? const <Map>[];
    return (
      list.map(Map<String, dynamic>.from).toList(),
      b['entries_has_more'] == true,
    );
  }

  /// كارت الحسابات: قراءة واحدة. الفشل بيتسجّل فى الحالة عشان الشاشة تقول
  /// «مقدرناش نجيب حسابك»، مش تختفى.
  Future<void> _loadBill() async {
    try {
      final b = await _repo.billing();
      if (isClosed) return;
      emit(state.copyWith(bill: b, billFailed: false, clearBillError: true));
    } catch (e) {
      if (isClosed) return;
      // كارت الحسابات متوقف للمتجر: يختفى (مش خطأ).
      if (e is ApiError && e.code == 'STORE_ACCOUNTS_HIDDEN') {
        emit(state.copyWith(clearBill: true, accountsHidden: true));
        return;
      }
      // أى فشل تانى: الكارت يقول «مقدرناش نجيب حسابك» بدل ما يختفى كأن
      // مفيش مستحقات. الاختفاء هنا معناه للمتجر إن حسابه متصفّي.
      emit(state.copyWith(billFailed: true, billError: _billErrorText(e)));
    }
  }

  /// «حاول تاني» لكارت الحسابات لوحده، من غير ما كارت الاشتراك يرجع لسبينر.
  Future<void> retryBilling() {
    emit(state.copyWith(billFailed: false, clearBillError: true));
    return _loadBill();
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

  String _billErrorText(Object e) {
    final m = T.errOf(e);
    return m == T.s('error') ? T.s('bill_load_failed') : m;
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
