import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

// ===================== splash =====================
// حالة شاشة البداية: اللوجو لحظة ثم التطبيق. المؤقّت جوه الكيوبت،
// فالودجت مالهاش أى حالة بنفسها.

sealed class SplashState extends Equatable {
  const SplashState();

  @override
  List<Object?> get props => const [];
}

/// لسه بنعرض اللوجو.
class SplashShowing extends SplashState {
  const SplashShowing();
}

/// خلصت المدة: اعرض التطبيق.
class SplashDone extends SplashState {
  const SplashDone();
}

class SplashCubit extends Cubit<SplashState> {
  SplashCubit({this.delay = const Duration(milliseconds: 1100)})
      : super(const SplashShowing()) {
    _t = Timer(delay, () {
      if (!isClosed) emit(const SplashDone());
    });
  }

  final Duration delay;
  Timer? _t;

  @override
  Future<void> close() {
    _t?.cancel();
    return super.close();
  }
}
