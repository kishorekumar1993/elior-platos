import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme.dart';
import 'providers/vendor_providers.dart';
import 'screens/vendor_login_screen.dart';
import 'screens/vendor_dashboard_orders_screens.dart';
import 'screens/vendor_food_inventory_screens.dart';
import 'screens/vendor_reports_profile_screens.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: EliorVendorApp()));
}

class EliorVendorApp extends ConsumerWidget {
  const EliorVendorApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(vendorAuthProvider);
    return MaterialApp(
      title: 'ELIOR PLATOS Vendor',
      debugShowCheckedModeBanner: false,
      theme: VendorTheme.light,
      home: auth.isAuthenticated ? const VendorShell() : const VendorLoginScreen(),
      builder: (context, child) {
        return LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth <= 540) {
              return child ?? const SizedBox.shrink();
            }
            return Container(
              color: const Color(0xFFE2E8F0),
              child: Center(
                child: Container(
                  width: 560,
                  height: constraints.maxHeight,
                  decoration: BoxDecoration(
                    color: VendorTheme.bg,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.14),
                        blurRadius: 32,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: child,
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class VendorShell extends StatefulWidget {
  const VendorShell({super.key});

  @override
  State<VendorShell> createState() => _VendorShellState();
}

class _VendorShellState extends State<VendorShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final screens = [
      VendorDashboardScreen(onNavigateToTab: (tab) => setState(() => _index = tab)),
      const VendorOrdersScreen(),
      const VendorFoodInventoryScreen(),
      const VendorReportsScreen(),
      const VendorProfileScreen(),
    ];

    return Scaffold(
      body: screens[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.receipt_long_outlined), label: 'Orders'),
          NavigationDestination(icon: Icon(Icons.fastfood_outlined), label: 'Food'),
          NavigationDestination(icon: Icon(Icons.bar_chart_outlined), label: 'Reports'),
          NavigationDestination(icon: Icon(Icons.person_outline), label: 'Profile'),
        ],
      ),
    );
  }
}
