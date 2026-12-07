import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/network/api.dart';
import '../core/models/blocked_phone.dart';
import '../screens/blocked_cache.dart';

// ===================== blocked phones =====================
// قائمة الأرقام المحظورة: تحميل، وفك الحظر. الكاش المشترك (BlockedCache)
// بيتحدّث هنا كمان عشان صف «حظر الرقم» فى شيت الطلب يشوف نفس القائمة.

class BlockedPhonesState extends Equatable {
  const BlockedPhonesState({this.items, this.unblockedTick = 0});

  /// null معناها «لسه بنحمّل».
  final List<BlockedPhone>? items;

  /// بيزيد بعد كل فك حظر ناجح، عشان الشاشة تعرض الرسالة مرة واحدة.
  final int unblockedTick;

  BlockedPhonesState copyWith({
    List<BlockedPhone>? items,
    int? unblockedTick,
  }) =>
      BlockedPhonesState(
        items: items ?? this.items,
        unblockedTick: unblockedTick ?? this.unblockedTick,
      );

  @override
  List<Object?> get props => [items, unblockedTick];
}

class BlockedPhonesCubit extends Cubit<BlockedPhonesState> {
  BlockedPhonesCubit() : super(const BlockedPhonesState()) {
    load();
  }

  Future<void> load() async {
    try {
      final j = await Api.call('GET', 'app/blocked-phones');
      final list = (j['items'] as List)
          .map((e) => BlockedPhone.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      BlockedCache.items = list;
      if (isClosed) return;
      emit(state.copyWith(items: list));
    } catch (_) {
      if (isClosed) return;
      emit(state.copyWith(items: const []));
    }
  }

  Future<void> unblock(BlockedPhone it) async {
    var done = false;
    try {
      await Api.call('DELETE', 'app/blocked-phones/${it.id}');
      done = true;
    } catch (_) {}
    if (isClosed) return;
    if (done) emit(state.copyWith(unblockedTick: state.unblockedTick + 1));
    load();
  }
}
