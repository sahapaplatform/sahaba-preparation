import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/di/locator.dart';
import '../../../core/network/api_error.dart';
import '../domain/activate_repo.dart';
import '../../../core/constants/i18n.dart';
import '../../../core/services/push.dart';
import '../../../core/services/secure_store.dart';

// ===================== activation =====================
// كل شغل التفعيل هنا: نداء السيرفر، حفظ التوكن واسم المتجر، وتسجيل الإشعارات.
// الشاشة بتعرض الحالة، وبتنقل للرئيسية لما التفعيل ينجح.

sealed class ActivateState extends Equatable {
  const ActivateState({this.canSubmit = false});

  /// فيه كود مكتوب فى الخانة؟ (الزرار بيتفتح على ده).
  final bool canSubmit;

  @override
  List<Object?> get props => [canSubmit];
}

/// قبل أى محاولة.
class ActivateIdle extends ActivateState {
  const ActivateIdle({super.canSubmit});
}

/// النداء شغال.
class ActivateBusy extends ActivateState {
  const ActivateBusy({super.canSubmit});
}

/// فشل، ومعاه النص اللى يتعرض للمستخدم.
class ActivateFailed extends ActivateState {
  const ActivateFailed(this.message, {super.canSubmit});

  final String message;

  @override
  List<Object?> get props => [message, canSubmit];
}

/// نجح: اسم المتجر اللى الشاشة بتنقل بيه للرئيسية.
class ActivateSucceeded extends ActivateState {
  const ActivateSucceeded(this.restaurantName);

  final String restaurantName;

  @override
  List<Object?> get props => [restaurantName];
}

class ActivateCubit extends Cubit<ActivateState> {
  ActivateCubit({ActivateRepo? repo})
      : _repo = repo ?? activateRepo(),
        super(const ActivateIdle());

  final ActivateRepo _repo;

  /// كل ما يتكتب حرف فى الخانة: الزرار يتفتح/يتقفل من غير setState فى الشاشة.
  void setCode(String code) {
    final canSubmit = code.trim().isNotEmpty;
    if (state.canSubmit == canSubmit) return;
    final s = state;
    if (s is ActivateIdle) {
      emit(ActivateIdle(canSubmit: canSubmit));
    } else if (s is ActivateBusy) {
      emit(ActivateBusy(canSubmit: canSubmit));
    } else if (s is ActivateFailed) {
      emit(ActivateFailed(s.message, canSubmit: canSubmit));
    }
    // ActivateSucceeded: الشاشة بتنقل خلاص، مفيش حالة تتبعت.
  }

  Future<void> activate(String code) async {
    if (state is ActivateBusy) return;
    // كود فاضي مبيتبعتش للسيرفر: رسالة واضحة بدل ما الزرار يبان كأنه مش شغال.
    if (code.trim().isEmpty) {
      emit(const ActivateFailed('اكتب كود المتجر الأول'));
      return;
    }
    emit(ActivateBusy(canSubmit: state.canSubmit));
    try {
      final j = await _repo.activate(code.trim());
      final prefs = await SharedPreferences.getInstance();
      await SecureStore.writeToken(j['token']);
      await prefs.setString('restaurant_name', j['restaurant']?['name'] ?? '');
      await prefs.setString('restaurant_slug', j['restaurant']?['slug'] ?? '');
      unawaited(registerPushToken());
      if (isClosed) return;
      emit(ActivateSucceeded(j['restaurant']?['name'] ?? ''));
    } on ApiError catch (e) {
      if (isClosed) return;
      emit(ActivateFailed(
          e.code == 'INVALID_CODE'
              ? T.s('activate_bad')
              : e.code == 'WRONG_APP_CODE'
                  ? T.s('activate_wrong_app')
                  : T.errOf(e),
          canSubmit: state.canSubmit));
    } catch (e) {
      if (isClosed) return;
      emit(ActivateFailed(T.errOf(e), canSubmit: state.canSubmit));
    }
  }
}
