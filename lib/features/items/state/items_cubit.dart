import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/di/locator.dart';
import '../domain/items_repo.dart';
import '../../../core/network/api_error.dart';

/// مفتاح «مفيش قيمة» فى copyWith عشان نقدر نرجّع failure لـnull.
const Object _unsetFailure = Object();

// ===================== items =====================
// تبويب المنيو: الأصناف ومجموعات الإضافات. كل تعديل بيتبعت للسيرفر، ولو فشل
// بيرجع زى ما كان وبيطلع رسالة خطأ.

class ItemsState {
  const ItemsState({
    this.items = const [],
    this.loading = true,
    this.failed = false,
    this.errorTick = 0,
    this.failure,
  });

  final List<dynamic> items;
  final bool loading;
  final bool failed;

  /// بيزيد مع كل فشل، عشان الشاشة تعرض رسالة الخطأ مرة واحدة لكل فشل.
  final int errorTick;

  /// سبب آخر فشل تحميل: شبكة ولا سيرفر.
  final ApiFailure? failure;

  // مش Equatable عن قصد: قائمة الأصناف شجرة كبيرة، والمقارنة القيمية على كل
  // emit أغلى من إعادة الرسم. كل emit بيرسم زى setState بالظبط.
  ItemsState copyWith({
    List<dynamic>? items,
    bool? loading,
    bool? failed,
    int? errorTick,
    Object? failure = _unsetFailure,
  }) =>
      ItemsState(
        items: items ?? this.items,
        loading: loading ?? this.loading,
        failed: failed ?? this.failed,
        errorTick: errorTick ?? this.errorTick,
        failure: identical(failure, _unsetFailure)
            ? this.failure
            : failure as ApiFailure?,
      );
}

class ItemsCubit extends Cubit<ItemsState> {
  ItemsCubit({ItemsRepo? repo})
      : _repo = repo ?? itemsRepo(),
        super(const ItemsState()) {
    load();
  }

  final ItemsRepo _repo;

  // One in-flight change per item: rapid flips must not race two PATCHes.
  final _toggling = <dynamic>{};

  Future<void> load() async {
    try {
      final got = await _repo.items();
      if (isClosed) return;
      emit(state.copyWith(
          items: got, loading: false, failed: false, failure: null));
    } catch (e) {
      if (isClosed) return;
      emit(state.copyWith(
          loading: false, failed: true, failure: ApiFailure.from(e)));
    }
  }

  /// زرار «حاول تاني»: يرجّع شاشة التحميل ثم يسأل السيرفر.
  Future<void> retry() async {
    emit(state.copyWith(loading: true, failed: false));
    await load();
  }

  Future<void> toggle(dynamic it, bool v) async {
    final id = it['id'];
    if (_toggling.contains(id)) return;
    _toggling.add(id);
    emit(state.copyWith(items: _updated(state.items, id, 'is_available', v)));
    try {
      await _repo.setAvailable(id, v);
    } catch (_) {
      _fail(id, 'is_available', !v);
    } finally {
      _toggling.remove(id);
    }
  }

  Future<void> toggleOption(dynamic o, bool v) async {
    final id = o['id'];
    if (_toggling.contains(id)) return;
    _toggling.add(id);
    emit(state.copyWith(items: _updated(state.items, id, 'is_active', v)));
    try {
      await _repo.setOptionActive(id, v);
    } catch (_) {
      _fail(id, 'is_active', !v);
    } finally {
      _toggling.remove(id);
    }
  }

  // One switch for a whole modifier group: sets every option in it on/off (options keep their own switches).
  Future<void> toggleGroup(dynamic g, bool v) async {
    for (final o in (g['options'] as List?) ?? []) {
      if ((o['is_active'] == true) != v) await toggleOption(o, v);
    }
  }

  void _fail(dynamic id, String key, Object? value) {
    if (isClosed) return;
    emit(state.copyWith(
      items: _updated(state.items, id, key, value),
      errorTick: state.errorTick + 1,
    ));
  }

  /// نسخة جديدة من شجرة الأصناف بعد ما يتغيّر مفتاح واحد فى العنصر/الخيار
  /// صاحب الـid. مفيش تعديل على أى ماب موجود: الحالة ثابتة.
  dynamic _updated(dynamic node, dynamic id, String key, Object? value) {
    if (node is List) {
      return [for (final e in node) _updated(e, id, key, value)];
    }
    if (node is Map) {
      final out = <String, dynamic>{};
      for (final e in node.entries) {
        out['${e.key}'] = _updated(e.value, id, key, value);
      }
      if (node['id'] == id) out[key] = value;
      return out;
    }
    return node;
  }
}
