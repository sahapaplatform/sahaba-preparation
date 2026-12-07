import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/i18n.dart';
import '../../../core/services/updater.dart';
import '../state/home_cubit.dart';
import '../../orders/presentation/orders.dart';
import '../../items/presentation/items.dart';
import '../../hours/presentation/hours.dart';
import '../../settings/presentation/settings.dart';

// ===================== home =====================

class HomeScreen extends StatelessWidget {
  final String restaurantName;
  final List<dynamic>? cachedOrders;
  const HomeScreen(
      {super.key, required this.restaurantName, this.cachedOrders});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => HomeCubit(),
      child: _HomeView(
          restaurantName: restaurantName, cachedOrders: cachedOrders),
    );
  }
}

class _HomeView extends StatefulWidget {
  final String restaurantName;
  final List<dynamic>? cachedOrders;
  const _HomeView({required this.restaurantName, this.cachedOrders});
  @override
  State<_HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<_HomeView> {
  // Pages are rebuilt on every build (NOT kept in a field): frozen widget
  // instances skip subtree rebuilds, which froze screens on language switch.
  // State is preserved anyway — element identity comes from type+position.
  List<Widget> get pages => [
        OrdersScreen(cachedOrders: widget.cachedOrders),
        ItemsScreen(),
        HoursScreen(),
        SettingsScreen(restaurantName: widget.restaurantName),
      ];

  @override
  void initState() {
    super.initState();
    // One-time per install: point the kitchen at the two system switches the
    // alarm depends on (notification permission, battery exemption).
    // Web has no alarm or system switches, so the prompt is mobile-only.
    if (kIsWeb) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => Updater.check(context));
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool('alerts_setup_prompted') == true || !mounted) return;
      await prefs.setBool('alerts_setup_prompted', true);
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(T.s('setup_alerts_title')),
          content: Text(T.s('setup_alerts_body')),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(T.s('later'))),
            FilledButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  context.read<HomeCubit>().selectTab(3);
                },
                child: Text(T.s('setup_now'))),
          ],
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<HomeCubit, HomeState>(
      builder: (context, state) => Scaffold(
        // IndexedStack keeps every tab alive: no refetch or lost scroll on
        // tab switches.
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: IndexedStack(index: state.tab, children: pages),
          ),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: state.tab,
          onDestinationSelected: (i) => context.read<HomeCubit>().selectTab(i),
          destinations: [
            NavigationDestination(
                icon: const Icon(Icons.receipt_long), label: T.s('orders')),
            NavigationDestination(
                icon: const Icon(Icons.fastfood), label: T.s('items')),
            NavigationDestination(
                icon: const Icon(Icons.schedule), label: T.s('hours')),
            NavigationDestination(
                icon: const Icon(Icons.settings), label: T.s('settings')),
          ],
        ),
      ),
    );
  }
}
