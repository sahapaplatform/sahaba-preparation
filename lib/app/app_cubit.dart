import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/constants/i18n.dart';

// ===================== app =====================
// حالة التطبيق العليا: اللغة، وهل المتجر متفعّل، واسم المتجر. الشاشات بتقرا
// منها، و`langNotifier` هى مصدر الحقيقة للغة (زى ما كانت) والكيوبت بيلحقها.

class AppState extends Equatable {
  const AppState({
    required this.lang,
    required this.activated,
    this.restaurantName,
  });

  final String lang;
  final bool activated;
  final String? restaurantName;

  AppState copyWith({
    String? lang,
    bool? activated,
    String? restaurantName,
  }) =>
      AppState(
        lang: lang ?? this.lang,
        activated: activated ?? this.activated,
        restaurantName: restaurantName ?? this.restaurantName,
      );

  @override
  List<Object?> get props => [lang, activated, restaurantName];
}

class AppCubit extends Cubit<AppState> {
  AppCubit({required bool activated, String? restaurantName})
      : super(AppState(
            lang: T.lang, activated: activated, restaurantName: restaurantName)) {
    langNotifier.addListener(_onLang);
  }

  /// أى تغيير فى اللغة من أى مكان فى التطبيق بيوصل هنا.
  void _onLang() {
    if (isClosed) return;
    if (langNotifier.value == state.lang) return;
    emit(state.copyWith(lang: langNotifier.value));
  }

  /// تبديل اللغة (الشاشة بتنادى دى، والـnotifier بيفضل هو المصدر).
  void setLang(String lang) {
    T.lang = lang;
    langNotifier.value = lang;
  }

  @override
  Future<void> close() {
    langNotifier.removeListener(_onLang);
    return super.close();
  }
}
