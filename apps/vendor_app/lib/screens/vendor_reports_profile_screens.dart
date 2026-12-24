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
      appBar: AppBar(title: const Text('Kitchen Sales & Analytics')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [VendorTheme.navy, VendorTheme.indigo],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('TOTAL VENDOR REVENUE', style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text('₹${kpis['totalSales'] ?? 0}',
                    style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w900)),
                const SizedBox(height: 6),
                Text('Settled Completed Sales: ₹${kpis['completedSales'] ?? 0}',
                    style: const TextStyle(color: Color(0xFFC7D2FE), fontSize: 13, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 2.1,
            children: [
              _statCard('Total Orders', '${kpis['totalOrders'] ?? 0}', VendorTheme.navy),
              _statCard('Completed', '${kpis['completedOrders'] ?? 0}', VendorTheme.teal),
              _statCard('Rejected', '${kpis['rejectedOrders'] ?? 0}', VendorTheme.danger),
              _statCard('Cancelled', '${kpis['cancelledOrders'] ?? 0}', VendorTheme.muted),
            ],
          ),
          const SizedBox(height: 18),
          const Text('Best-Selling Dishes', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: VendorTheme.navy)),
          const SizedBox(height: 8),
          if (popular.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text('No completed sales data yet.', style: TextStyle(color: VendorTheme.muted)),
              ),
            )
          else
            ...popular.asMap().entries.map((entry) {
              final idx = entry.key;
              final p = entry.value;
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: idx == 0 ? VendorTheme.accentLight : VendorTheme.indigoLight,
                    child: Text('#${idx + 1}',
                        style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: idx == 0 ? VendorTheme.accent : VendorTheme.indigo)),
                  ),
                  title: Text(p['name'].toString(), style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text('${p['quantity']} portions sold'),
                  trailing: Text('₹${p['revenue']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _statCard(String label, String value, Color col) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(label, style: const TextStyle(fontSize: 11.5, color: VendorTheme.muted, fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: col)),
          ],
        ),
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
      appBar: AppBar(title: const Text('Kitchen Profile')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [VendorTheme.navy, VendorTheme.navySoft]),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                const CircleAvatar(
                  radius: 34,
                  backgroundColor: VendorTheme.indigo,
                  child: Icon(Icons.storefront_rounded, color: Colors.white, size: 34),
                ),
                const SizedBox(height: 12),
                Text(vendor['name']?.toString() ?? '',
                    style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: Colors.white)),
                const SizedBox(height: 3),
                Text('${vendor['businessName'] ?? ''} • ${vendor['id'] ?? ''}',
                    style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12.5)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Column(
              children: [
                ListTile(leading: const Icon(Icons.person_outline), title: const Text('Manager'), subtitle: Text(user['name']?.toString() ?? '')),
                const Divider(height: 1),
                ListTile(leading: const Icon(Icons.email_outlined), title: const Text('Email'), subtitle: Text(vendor['email']?.toString() ?? '')),
                const Divider(height: 1),
                ListTile(leading: const Icon(Icons.phone_outlined), title: const Text('Phone'), subtitle: Text(vendor['phone']?.toString() ?? '')),
                const Divider(height: 1),
                ListTile(leading: const Icon(Icons.location_on_outlined), title: const Text('Cafeteria'), subtitle: Text(vendor['cafeteriaId']?.toString() ?? '')),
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
