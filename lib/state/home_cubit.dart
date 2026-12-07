import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

// ===================== home =====================
// التاب المفتوح فى الشاشة الأساسية، وبس: الشاشة بترسم الرقم ده.

class HomeState extends Equatable {
  const HomeState({this.tab = 0});

  final int tab;

  HomeState copyWith({int? tab}) => HomeState(tab: tab ?? this.tab);

  @override
  List<Object?> get props => [tab];
}

class HomeCubit extends Cubit<HomeState> {
  HomeCubit() : super(const HomeState());

  void selectTab(int i) {
    if (i == state.tab) return;
    emit(state.copyWith(tab: i));
  }
}
