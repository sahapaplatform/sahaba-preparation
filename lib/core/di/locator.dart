import 'package:get_it/get_it.dart';

import '../../features/activate/domain/activate_repo.dart';
import '../../features/blocked_phones/domain/blocked_phones_repo.dart';
import '../../features/hours/domain/hours_repo.dart';
import '../../features/items/domain/items_repo.dart';
import '../../features/orders/domain/orders_repo.dart';
import '../../features/settings/domain/settings_repo.dart';

// ===================== DI =====================
// تسجيل الـRepos يدوى (بدون codegen). الكيوبتات بتاخد الريبو من الدالة اللى
// تحت، والاختبارات بتعمل override بالـfake على نفس الـlocator.

final GetIt getIt = GetIt.instance;

void setupLocator() {
  if (getIt.isRegistered<ActivateRepo>()) return;
  getIt.registerLazySingleton<ActivateRepo>(() => const ApiActivateRepo());
  getIt.registerLazySingleton<OrdersRepo>(() => const ApiOrdersRepo());
  getIt.registerLazySingleton<ItemsRepo>(() => const ApiItemsRepo());
  getIt.registerLazySingleton<HoursRepo>(() => const ApiHoursRepo());
  getIt.registerLazySingleton<SettingsRepo>(() => const ApiSettingsRepo());
  getIt.registerLazySingleton<BlockedPhonesRepo>(
      () => const ApiBlockedPhonesRepo());
}

// مخارج مختصرة: كل واحدة بتتأكد إن التسجيل حصل، فمفيش كراش لو حد بنى كيوبت
// من غير ما ينادى setupLocator (اختبار ويدجت مثلاً).
ActivateRepo activateRepo() {
  setupLocator();
  return getIt<ActivateRepo>();
}

OrdersRepo ordersRepo() {
  setupLocator();
  return getIt<OrdersRepo>();
}

ItemsRepo itemsRepo() {
  setupLocator();
  return getIt<ItemsRepo>();
}

HoursRepo hoursRepo() {
  setupLocator();
  return getIt<HoursRepo>();
}

SettingsRepo settingsRepo() {
  setupLocator();
  return getIt<SettingsRepo>();
}

BlockedPhonesRepo blockedPhonesRepo() {
  setupLocator();
  return getIt<BlockedPhonesRepo>();
}
