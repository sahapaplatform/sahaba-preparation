import 'dart:async';
import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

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
    this.tilesTick = 0,
  });

  final Map<String, dynamic>? sub;
  final Map<String, dynamic>? bill;
  final bool loading;

  /// الأدمن قفل كارت الحسابات: مفيش كارت اشتراك ولا حسابات.
  final bool accountsHidden;

  /// بيزيد لما تيل الإشعارات يطلب يتحدّث فى مكانه (بعد إعادة تسجيل التوكن).
  final int tilesTick;

  SettingsState copyWith({
    Map<String, dynamic>? sub,
    bool clearSub = false,
    Map<String, dynamic>? bill,
    bool clearBill = false,
    bool? loading,
    bool? accountsHidden,
    int? tilesTick,
  }) =>
      SettingsState(
        sub: clearSub ? null : (sub ?? this.sub),
        bill: clearBill ? null : (bill ?? this.bill),
        loading: loading ?? this.loading,
        accountsHidden: accountsHidden ?? this.accountsHidden,
        tilesTick: tilesTick ?? this.tilesTick,
      );

  @override
  List<Object?> get props => [sub, bill, loading, accountsHidden, tilesTick];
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
      ));
    } catch (e) {
      if (isClosed) return;
      emit(state.copyWith(
        loading: false,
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
