import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/di/locator.dart';
import '../domain/hours_repo.dart';
import '../../../core/network/api_error.dart';

/// مفتاح «مفيش قيمة» فى copyWith عشان نقدر نرجّع failure لـnull.
const Object _unsetFailure = Object();

// ===================== hours =====================
// مواعيد العمل: الأيام السبعة، التحميل/الفشل، وحالة الحفظ.
// اختيار الوقت نفسه (showTimePicker) فى الشاشة، والكيوبت بيستقبل القيمة بس.

List<Map<String, dynamic>> defaultHours() => List.generate(
    7,
    (d) => {
          'day_of_week': d,
          'is_closed': false,
          'opens_at': '10:00',
          'closes_at': '23:59',
        });

class HoursState extends Equatable {
  const HoursState({
    List<Map<String, dynamic>>? hours,
    this.loading = true,
    this.failed = false,
    this.saving = false,
    this.messageKey,
    this.messageTick = 0,
    this.failure,
  }) : hours = hours ?? const [];

  /// Defaults mean the screen can never index an empty list after a failed
  /// load (used to crash with RangeError offline).
  final List<Map<String, dynamic>> hours;
  final bool loading;
  final bool failed;
  final bool saving;

  /// مفتاح رسالة الحفظ (saved / error) وعدّادها: الشاشة بتعرضها مرة واحدة.
  final String? messageKey;
  final int messageTick;

  /// سبب آخر فشل تحميل: شبكة ولا سيرفر.
  final ApiFailure? failure;

  HoursState copyWith({
    List<Map<String, dynamic>>? hours,
    bool? loading,
    bool? failed,
    bool? saving,
    String? messageKey,
    int? messageTick,
    Object? failure = _unsetFailure,
  }) =>
      HoursState(
        hours: hours ?? this.hours,
        loading: loading ?? this.loading,
        failed: failed ?? this.failed,
        saving: saving ?? this.saving,
        messageKey: messageKey ?? this.messageKey,
        messageTick: messageTick ?? this.messageTick,
        failure: identical(failure, _unsetFailure)
            ? this.failure
            : failure as ApiFailure?,
      );

  @override
  List<Object?> get props =>
      [hours, loading, failed, saving, messageKey, messageTick, failure];
}

class HoursCubit extends Cubit<HoursState> {
  HoursCubit({HoursRepo? repo})
      : _repo = repo ?? hoursRepo(),
        super(HoursState(hours: defaultHours())) {
    load();
  }

  final HoursRepo _repo;

  Future<void> load() async {
    try {
      final list = await _repo.hours();
      final got = {for (final h in list) h['day_of_week'] as int: h};
      if (isClosed) return;
      emit(state.copyWith(
        hours: List.generate(
            7,
            (d) => {
                  'day_of_week': d,
                  'is_closed': got[d]?['is_closed'] ?? false,
                  'opens_at': (got[d]?['opens_at'] ?? '10:00').toString(),
                  'closes_at': (got[d]?['closes_at'] ?? '23:59').toString(),
                }),
        loading: false,
        failed: false,
        failure: null,
      ));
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

  Future<void> save() async {
    emit(state.copyWith(saving: true));
    try {
      await _repo.save(state.hours);
      if (isClosed) return;
      emit(state.copyWith(
          saving: false,
          messageKey: 'saved',
          messageTick: state.messageTick + 1));
    } catch (_) {
      if (isClosed) return;
      emit(state.copyWith(
          saving: false,
          messageKey: 'error',
          messageTick: state.messageTick + 1));
    }
  }

  /// تبديل «مفتوح/مقفول» ليوم.
  void setOpen(int day, bool open) {
    final list = <Map<String, dynamic>>[];
    for (var d = 0; d < state.hours.length; d++) {
      final row = state.hours[d];
      if (d == day) {
        list.add({...row, 'is_closed': !open});
      } else {
        list.add(row);
      }
    }
    emit(state.copyWith(hours: list));
  }

  /// تغيير وقت الفتح أو القفل ليوم (بعد ما المستخدم يختار من الساعة).
  void setTime(int day, bool open, String value) {
    final list = <Map<String, dynamic>>[];
    for (var d = 0; d < state.hours.length; d++) {
      final row = state.hours[d];
      if (d == day) {
        list.add({
          ...row,
          ...(open ? {'opens_at': value} : {'closes_at': value}),
        });
      } else {
        list.add(row);
      }
    }
    emit(state.copyWith(hours: list));
  }
}
