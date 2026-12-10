// كيوبت وهمى للشيت: قائمة طلبات جاهزة + سجل إلغاء، من غير شبكة ولا تايمرز.
// الشيت بيقرا من `OrderSheetSource` بس، فده كل اللى محتاجه التيست.
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:restaurant/features/order_sheet/state/order_sheet_source.dart';
import 'package:restaurant/features/orders/state/orders_cubit.dart';

class FakeOrderSheetSource extends Cubit<OrdersState>
    implements OrderSheetSource {
  FakeOrderSheetSource(List<dynamic> orders)
      : super(OrdersState(orders: orders, loading: false));

  final gone = <String>{};

  @override
  bool isGone(String id) => gone.contains(id);

  void setOrders(List<dynamic> orders) => emit(state.copyWith(orders: orders));
}
