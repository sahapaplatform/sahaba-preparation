import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/di/locator.dart';
import '../domain/blocked_phones_repo.dart';
import '../domain/blocked_phone.dart';
import '../domain/blocked_cache.dart';

// ===================== block phone button =====================
// زرار «حظر الرقم» تحت تليفون العميل فى شيت الطلب: هل الرقم محظور، تأكيد
// الحظر جوه الشيت، والحالة اللى الزرار بيعرضها.
//
// القائمة نفسها (BlockedCache) مشتركة مع شاشة الأرقام المحظورة، فمفيش نداء
// شبكة لكل شيت: الطلب الواحد بيتعمل مرة والكل بيستناه.

class BlockPhoneState extends Equatable {
  const BlockPhoneState({
    this.blockedId,
    this.ask = false,
    this.busy = false,
    this.loading = false,
    this.unknown = false,
    this.messageKey,
    this.messageTick = 0,
  });

  final String? blockedId;

  /// تأكيد جوه نفس الشيت، مش dialog فوقه.
  final bool ask;
  final bool busy;

  /// لسه بنتأكد من القائمة أول مرة.
  final bool loading;

  /// القائمة مش معروفة: النداء فشل. الصف يقول «مش عارفين حالة الرقم» + «حاول
  /// تاني»، ومبيعرضش «حظر الرقم» لأن ده قرار (مسموح) وانت مش متأكد منه.
  final bool unknown;

  /// مفتاح نص الرسالة اللى تتعرض مرة واحدة (blocked_done / unblocked_done).
  final String? messageKey;
  final int messageTick;

  BlockPhoneState copyWith({
    String? blockedId,
    bool clearBlockedId = false,
    bool? ask,
    bool? busy,
    bool? loading,
    bool? unknown,
    String? messageKey,
    int? messageTick,
  }) =>
      BlockPhoneState(
        blockedId: clearBlockedId ? null : (blockedId ?? this.blockedId),
        ask: ask ?? this.ask,
        busy: busy ?? this.busy,
        loading: loading ?? this.loading,
        unknown: unknown ?? this.unknown,
        messageKey: messageKey ?? this.messageKey,
        messageTick: messageTick ?? this.messageTick,
      );

  @override
  List<Object?> get props =>
      [blockedId, ask, busy, loading, unknown, messageKey, messageTick];
}

class BlockPhoneCubit extends Cubit<BlockPhoneState> {
  BlockPhoneCubit({required this.phone, BlockedPhonesRepo? repo})
      : _repo = repo ?? blockedPhonesRepo(),
        super(BlockPhoneState(
          blockedId: _idFor(BlockedCache.items, phone),
          loading: BlockedCache.items == null && !BlockedCache.tried,
          unknown: BlockedCache.items == null && BlockedCache.tried,
        )) {
    _refresh();
  }

  final String phone;
  final BlockedPhonesRepo _repo;

  static String? _idFor(List<BlockedPhone>? items, String phone) {
    if (items == null) return null;
    String? id;
    for (final e in items) {
      if (e.phone == phone) id = e.id;
    }
    return id;
  }

  /// التحديث في الخلفية: مبيستناش الشيت خالص، ومهلة أطول من أسوأ حالة
  /// (٢٠ ثانية للطلب + ٢٠ ثانية لإعادة المحاولة + وقت قيام الدالة من الأول).
  Future<void> _refresh() async {
    var f = BlockedCache.inflight;
    if (f == null) {
      f = _load();
      BlockedCache.inflight = f;
    }
    try {
      await f;
    } catch (_) {}
    if (identical(BlockedCache.inflight, f)) BlockedCache.inflight = null;
    if (isClosed) return;
    emit(state.copyWith(
      blockedId: _idFor(BlockedCache.items, phone),
      clearBlockedId: _idFor(BlockedCache.items, phone) == null,
      // لو الطلب فشل أو خلص من غير قيمة: الصف يبقى شغال بدل ما يفضل
      // «بنتأكد…» للأبد.
      loading: BlockedCache.items == null && !BlockedCache.tried,
      // ومش عارفين يعنى مش عارفين: مش نعرض قرار (مسموح/محظور) على شك.
      unknown: BlockedCache.items == null && BlockedCache.tried,
    ));
  }

  /// «حاول تاني» لما القائمة مش معروفة: قراءة جديدة من الأول.
  Future<void> retry() async {
    BlockedCache.tried = false;
    BlockedCache.inflight = null;
    emit(state.copyWith(unknown: false, loading: true));
    await _refresh();
  }

  Future<void> _load() async {
    try {
      BlockedCache.items =
          await _repo.list().timeout(const Duration(seconds: 90));
    } catch (_) {
      // شبكة بطيئة أو مقطوعة: القيمة المحفوظة بتفضل زى ما هي، والصف بيفضل شغال عليها.
    } finally {
      BlockedCache.tried = true;
    }
  }

  Future<void> toggle() async {
    if (state.busy || state.loading || state.unknown) return;
    // واحد في المرة: التأكيد بيتفتح جوه الشيت نفسه، مفيش dialog فوق الشيت.
    if (state.blockedId == null && !state.ask) {
      emit(state.copyWith(ask: true));
      return;
    }
    emit(state.copyWith(ask: false, busy: true));
    final wasBlocked = state.blockedId != null;
    try {
      if (wasBlocked) {
        final id = state.blockedId!;
        await _repo.remove(id);
        BlockedCache.items =
            BlockedCache.items?.where((e) => e.id != id).toList();
        if (!isClosed) {
          emit(state.copyWith(
              clearBlockedId: true,
              messageKey: 'unblocked_done',
              messageTick: state.messageTick + 1));
        }
      } else {
        final id = await _repo.add(phone);
        if (id != null) {
          BlockedCache.items = [
            BlockedPhone(id: id, phone: phone),
            ...?BlockedCache.items,
          ];
        } else {
          BlockedCache.items = null;
        }
        if (!isClosed) {
          emit(state.copyWith(
            blockedId: id,
            clearBlockedId: id == null,
            messageKey: 'blocked_done',
            messageTick: state.messageTick + 1,
          ));
        }
      }
    } catch (_) {
      // الفشل ليه رسالته: قبل كده كان الخطأ بيتبلع والزرار يرجع لحاله كأن حاجة
      // محصلتش، والمتجر يحسب الرقم اتحظر وهو ما اتحظرش.
      if (!isClosed) {
        emit(state.copyWith(
            messageKey: 'error', messageTick: state.messageTick + 1));
      }
    } finally {
      if (!isClosed) emit(state.copyWith(busy: false));
    }
    if (BlockedCache.items == null) _refresh();
  }

  /// إلغاء التأكيد من غير أى نداء.
  void cancelAsk() => emit(state.copyWith(ask: false));
}
