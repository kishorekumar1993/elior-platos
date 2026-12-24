import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme.dart';
import '../providers/vendor_providers.dart';

class VendorReportsScreen extends ConsumerWidget {
  const VendorReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ops = ref.watch(vendorOpsProvider);
    final kpis = Map<String, dynamic>.from(ops.report?['kpis'] ?? {});
    final popular = List<Map<String, dynamic>>.from(ops.report?['popularFoodItems'] ?? []);

    return Scaffold(
      appBar: AppBar(title: const Text('Vendor Sales & Reports')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: VendorTheme.navy,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('TOTAL VENDOR SALES', style: TextStyle(color: Colors.white70, fontSize: 11)),
                  const SizedBox(height: 6),
                  Text('₹${kpis['totalSales'] ?? 0}',
                      style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  Text('Completed Sales: ₹${kpis['completedSales'] ?? 0}',
                      style: const TextStyle(color: Colors.white70, fontSize: 13)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                ListTile(title: const Text('Total Orders'), trailing: Text('${kpis['totalOrders'] ?? 0}', style: const TextStyle(fontWeight: FontWeight.w800))),
                const Divider(height: 1),
                ListTile(title: const Text('Completed Orders'), trailing: Text('${kpis['completedOrders'] ?? 0}', style: const TextStyle(fontWeight: FontWeight.w800, color: VendorTheme.teal))),
                const Divider(height: 1),
                ListTile(title: const Text('Rejected Orders'), trailing: Text('${kpis['rejectedOrders'] ?? 0}', style: const TextStyle(fontWeight: FontWeight.w800, color: VendorTheme.danger))),
                const Divider(height: 1),
                ListTile(title: const Text('Cancelled Orders'), trailing: Text('${kpis['cancelledOrders'] ?? 0}', style: const TextStyle(fontWeight: FontWeight.w800))),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text('Best-Selling Food Items', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          ...popular.map((p) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  title: Text(p['name'].toString(), style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text('${p['quantity']} units sold'),
                  trailing: Text('₹${p['revenue']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                ),
              )),
        ],
      ),
    );
  }
}

class VendorProfileScreen extends ConsumerStatefulWidget {
  const VendorProfileScreen({super.key});

  @override
  ConsumerState<VendorProfileScreen> createState() => _VendorProfileScreenState();
}

class _VendorProfileScreenState extends ConsumerState<VendorProfileScreen> {
  bool _soundAlerts = true;

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(vendorAuthProvider);
    final user = auth.user ?? {};
    final vendor = auth.vendor ?? {};

    return Scaffold(
      appBar: AppBar(title: const Text('Vendor Profile & Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  const CircleAvatar(
                    radius: 32,
                    backgroundColor: VendorTheme.indigo,
                    child: Icon(Icons.storefront, color: Colors.white, size: 32),
                  ),
                  const SizedBox(height: 10),
                  Text(vendor['name']?.toString() ?? '', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  Text('${vendor['businessName'] ?? ''} • ${vendor['id'] ?? ''}',
                      style: const TextStyle(color: VendorTheme.muted, fontSize: 12.5)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                ListTile(title: const Text('Contact Name'), subtitle: Text(user['name']?.toString() ?? '')),
                const Divider(height: 1),
                ListTile(title: const Text('Email'), subtitle: Text(vendor['email']?.toString() ?? '')),
                const Divider(height: 1),
                ListTile(title: const Text('Phone'), subtitle: Text(vendor['phone']?.toString() ?? '')),
                const Divider(height: 1),
                ListTile(title: const Text('Cafeteria Location'), subtitle: Text(vendor['cafeteriaId']?.toString() ?? '')),
                const Divider(height: 1),
                ListTile(title: const Text('Account Status'), subtitle: Text('${vendor['approvalStatus']} • ${vendor['status']}')),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('New Order Push & Sound Alerts'),
                  value: _soundAlerts,
                  onChanged: (v) => setState(() => _soundAlerts = v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(backgroundColor: VendorTheme.navy),
            onPressed: () => ref.read(vendorAuthProvider.notifier).logout(),
            icon: const Icon(Icons.logout),
            label: const Text('Sign Out'),
          ),
        ],
      ),
    );
  }
}
