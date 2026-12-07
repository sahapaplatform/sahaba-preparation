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
  const ActivateState();

  @override
  List<Object?> get props => const [];
}

/// قبل أى محاولة.
class ActivateIdle extends ActivateState {
  const ActivateIdle();
}

/// النداء شغال.
class ActivateBusy extends ActivateState {
  const ActivateBusy();
}

/// فشل، ومعاه النص اللى يتعرض للمستخدم.
class ActivateFailed extends ActivateState {
  const ActivateFailed(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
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

  Future<void> activate(String code) async {
    if (state is ActivateBusy) return;
    // كود فاضي مبيتبعتش للسيرفر: رسالة واضحة بدل ما الزرار يبان كأنه مش شغال.
    if (code.trim().isEmpty) {
      emit(const ActivateFailed('اكتب كود المتجر الأول'));
      return;
    }
    emit(const ActivateBusy());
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
      emit(ActivateFailed(e.code == 'INVALID_CODE'
          ? T.s('activate_bad')
          : e.code == 'WRONG_APP_CODE'
              ? T.s('activate_wrong_app')
              : T.errOf(e)));
    } catch (e) {
      if (isClosed) return;
      emit(ActivateFailed(T.errOf(e)));
    }
  }
}
