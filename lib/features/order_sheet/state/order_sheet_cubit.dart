import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

// ===================== order sheet =====================
// حالة شيت تفاصيل الطلب: هل بنكتب سبب الإلغاء ولا لأ. باقى الشيت بيقرا
// الطلب اللى جاله، والخطوات بتتبعت للكيوبت بتاع الطلبات.

class OrderSheetState extends Equatable {
  const OrderSheetState({this.cancelling = false});

  /// بنكتب سبب الإلغاء جوه الشيت نفسه، مش فى dialog فوقه.
  final bool cancelling;

  OrderSheetState copyWith({bool? cancelling}) =>
      OrderSheetState(cancelling: cancelling ?? this.cancelling);

  @override
  List<Object?> get props => [cancelling];
}

class OrderSheetCubit extends Cubit<OrderSheetState> {
  OrderSheetCubit() : super(const OrderSheetState());

  void startCancel() => emit(state.copyWith(cancelling: true));

  void cancelBack() => emit(state.copyWith(cancelling: false));
}
