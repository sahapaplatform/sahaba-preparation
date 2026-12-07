import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/network/api.dart';
import '../core/models/blocked_phone.dart';
import '../screens/blocked_cache.dart';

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
    this.messageKey,
    this.messageTick = 0,
  });

  final String? blockedId;

  /// تأكيد جوه نفس الشيت، مش dialog فوقه.
  final bool ask;
  final bool busy;

  /// لسه بنتأكد من القائمة أول مرة.
  final bool loading;

  /// مفتاح نص الرسالة اللى تتعرض مرة واحدة (blocked_done / unblocked_done).
  final String? messageKey;
  final int messageTick;

  BlockPhoneState copyWith({
    String? blockedId,
    bool clearBlockedId = false,
    bool? ask,
    bool? busy,
    bool? loading,
    String? messageKey,
    int? messageTick,
  }) =>
      BlockPhoneState(
        blockedId: clearBlockedId ? null : (blockedId ?? this.blockedId),
        ask: ask ?? this.ask,
        busy: busy ?? this.busy,
        loading: loading ?? this.loading,
        messageKey: messageKey ?? this.messageKey,
        messageTick: messageTick ?? this.messageTick,
      );

  @override
  List<Object?> get props =>
      [blockedId, ask, busy, loading, messageKey, messageTick];
}

class BlockPhoneCubit extends Cubit<BlockPhoneState> {
  BlockPhoneCubit({required this.phone})
      : super(BlockPhoneState(
          blockedId: _idFor(BlockedCache.items, phone),
          loading: BlockedCache.items == null && !BlockedCache.tried,
        )) {
    _refresh();
  }

  final String phone;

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
    ));
  }

  Future<void> _load() async {
    try {
      final j = await Api.call('GET', 'app/blocked-phones')
          .timeout(const Duration(seconds: 90));
      BlockedCache.items = (j['items'] as List)
          .map((e) => BlockedPhone.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      // شبكة بطيئة أو مقطوعة: القيمة المحفوظة بتفضل زى ما هي، والصف بيفضل شغال عليها.
    } finally {
      BlockedCache.tried = true;
    }
  }

  Future<void> toggle() async {
    if (state.busy || state.loading) return;
    // واحد في المرة: التأكيد بيتفتح جوه الشيت نفسه، مفيش dialog فوق الشيت.
    if (state.blockedId == null && !state.ask) {
      emit(state.copyWith(ask: true));
      return;
    }
    emit(state.copyWith(ask: false, busy: true));
    final wasBlocked = state.blockedId != null;
    try {
      if (wasBlocked) {
        final id = state.blockedId;
        await Api.call('DELETE', 'app/blocked-phones/$id');
        BlockedCache.items =
            BlockedCache.items?.where((e) => e.id != id).toList();
        if (!isClosed) {
          emit(state.copyWith(clearBlockedId: true, messageKey: 'unblocked_done'));
        }
      } else {
        final j = await Api.call('POST', 'app/blocked-phones',
            body: {'phone': phone});
        final item = j['item'];
        final id = item is Map ? '${item['id']}' : null;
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
          ));
        }
      }
    } catch (_) {
    } finally {
      if (!isClosed) emit(state.copyWith(busy: false));
    }
    if (BlockedCache.items == null) _refresh();
  }

  /// إلغاء التأكيد من غير أى نداء.
  void cancelAsk() => emit(state.copyWith(ask: false));
}
