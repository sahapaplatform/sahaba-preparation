import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/di/locator.dart';
import '../domain/blocked_phones_repo.dart';
import '../domain/blocked_phone.dart';
import '../domain/blocked_cache.dart';
import '../../../core/network/api_error.dart';

/// مفتاح «مفيش قيمة» فى copyWith عشان نقدر نرجّع failure لـnull.
const Object _unsetFailure = Object();

// ===================== blocked phones =====================
// قائمة الأرقام المحظورة: تحميل، وفك الحظر. الكاش المشترك (BlockedCache)
// بيتحدّث هنا كمان عشان صف «حظر الرقم» فى شيت الطلب يشوف نفس القائمة.

class BlockedPhonesState extends Equatable {
  const BlockedPhonesState({
    this.items,
    this.failed = false,
    this.messageKey,
    this.messageTick = 0,
    this.failure,
  });

  /// null معناها «لسه بنحمّل».
  final List<BlockedPhone>? items;

  /// التحميل فشل: الشاشة تقول «مقدرناش نجيب الأرقام» + «حاول تاني»، مش
  /// «مفيش أرقام محظورة». القائمة الفاضية معناها إن النداء رجع ومفيش أرقام.
  final bool failed;

  /// مفتاح الرسالة اللى تتعرض مرة واحدة (unblocked_done / error).
  final String? messageKey;
  final int messageTick;

  /// سبب آخر فشل تحميل: شبكة ولا سيرفر.
  final ApiFailure? failure;

  BlockedPhonesState copyWith({
    List<BlockedPhone>? items,
    bool? failed,
    String? messageKey,
    int? messageTick,
    Object? failure = _unsetFailure,
  }) =>
      BlockedPhonesState(
        items: items ?? this.items,
        failed: failed ?? this.failed,
        messageKey: messageKey ?? this.messageKey,
        messageTick: messageTick ?? this.messageTick,
        failure: identical(failure, _unsetFailure)
            ? this.failure
            : failure as ApiFailure?,
      );

  @override
  List<Object?> get props =>
      [items, failed, messageKey, messageTick, failure];
}

class BlockedPhonesCubit extends Cubit<BlockedPhonesState> {
  BlockedPhonesCubit({BlockedPhonesRepo? repo})
      : _repo = repo ?? blockedPhonesRepo(),
        super(const BlockedPhonesState()) {
    load();
  }

  final BlockedPhonesRepo _repo;

  Future<void> load() async {
    try {
      final list = await _repo.list();
      BlockedCache.items = list;
      if (isClosed) return;
      emit(state.copyWith(items: list, failed: false));
    } catch (e) {
      if (isClosed) return;
      // مش «مفيش أرقام محظورة»: النداء فشل ومش عارفين القائمة أصلاً.
      emit(state.copyWith(failed: true, failure: ApiFailure.from(e)));
    }
  }

  /// «حاول تاني» بعد فشل التحميل.
  Future<void> retry() {
    emit(state.copyWith(failed: false));
    return load();
  }

  Future<void> unblock(BlockedPhone it) async {
    var done = false;
    try {
      await _repo.remove(it.id);
      done = true;
    } catch (_) {}
    if (isClosed) return;
    // الفشل ليه رسالته: قبل كده كان الخطأ بيتبلع والمتجر يحسب إن الرقم اتفك.
    emit(state.copyWith(
        messageKey: done ? 'unblocked_done' : 'error',
        messageTick: state.messageTick + 1));
    load();
  }
}
