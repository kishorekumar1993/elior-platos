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

    final totalOrders = (kpis['totalOrders'] as num?)?.toInt() ?? 0;
    final completedOrders = (kpis['completedOrders'] as num?)?.toInt() ?? 0;
    final totalSales = (kpis['totalSales'] as num?)?.toDouble() ?? 0;
    final completionRate = totalOrders > 0 ? ((completedOrders / totalOrders) * 100).round() : 0;
    final maxRevenue = popular.isNotEmpty
        ? popular.fold<double>(1, (m, p) {
            final r = (p['revenue'] as num?)?.toDouble() ?? 0;
            return r > m ? r : m;
          })
        : 1.0;

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () => ref.read(vendorOpsProvider.notifier).refreshAll(),
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Container(
                padding: EdgeInsets.fromLTRB(18, MediaQuery.of(context).padding.top + 14, 18, 22),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF0F172A), Color(0xFF1E1B4B), Color(0xFF312E81)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Kitchen Sales & Analytics',
                              style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Revenue, fulfillment rate & top dishes',
                              style: TextStyle(color: Color(0xFFC7D2FE), fontSize: 12),
                            ),
                          ],
                        ),
                        IconButton(
                          onPressed: () => ref.read(vendorOpsProvider.notifier).refreshAll(),
                          icon: const Icon(Icons.refresh_rounded, color: Colors.white70),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'TOTAL VENDOR REVENUE',
                                  style: TextStyle(color: Color(0xFFC7D2FE), fontSize: 10.5, fontWeight: FontWeight.w800, letterSpacing: 0.6),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '₹${totalSales.toStringAsFixed(0)}',
                                  style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  'Settled Sales: ₹${kpis['completedSales'] ?? 0}',
                                  style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12, fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(
                              color: VendorTheme.teal.withValues(alpha: 0.22),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: const Color(0xFF2DD4BF)),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  '$completionRate%',
                                  style: const TextStyle(color: Color(0xFF2DD4BF), fontSize: 20, fontWeight: FontWeight.w900),
                                ),
                                const Text(
                                  'Fulfilled',
                                  style: TextStyle(color: Colors.white70, fontSize: 10.5, fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 2.0,
                    children: [
                      _statCard('Total Orders', '$totalOrders', VendorTheme.navy, Icons.receipt_long_rounded),
                      _statCard('Completed', '$completedOrders', VendorTheme.teal, Icons.check_circle_rounded),
                      _statCard('Rejected', '${kpis['rejectedOrders'] ?? 0}', VendorTheme.danger, Icons.cancel_rounded),
                      _statCard('Cancelled', '${kpis['cancelledOrders'] ?? 0}', VendorTheme.muted, Icons.block_rounded),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Best-Selling Dishes',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: VendorTheme.navy),
                  ),
                  const SizedBox(height: 10),
                  if (popular.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(
                          child: Text('No completed sales data yet.', style: TextStyle(color: VendorTheme.muted)),
                        ),
                      ),
                    )
                  else
                    ...popular.asMap().entries.map((entry) {
                      final idx = entry.key;
                      final p = entry.value;
                      final rev = (p['revenue'] as num?)?.toDouble() ?? 0;
                      final ratio = (rev / maxRevenue).clamp(0.0, 1.0);
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: VendorTheme.border),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 17,
                                  backgroundColor: idx == 0 ? VendorTheme.accentLight : VendorTheme.indigoLight,
                                  child: Text(
                                    '#${idx + 1}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 12,
                                      color: idx == 0 ? VendorTheme.accent : VendorTheme.indigo,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(p['name'].toString(), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                                      Text(
                                        '${p['quantity']} portions sold',
                                        style: const TextStyle(fontSize: 12, color: VendorTheme.muted),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  '₹${rev.toStringAsFixed(0)}',
                                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15.5, color: VendorTheme.navy),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: ratio,
                                minHeight: 6,
                                backgroundColor: VendorTheme.bg,
                                color: idx == 0 ? VendorTheme.accent : VendorTheme.indigo,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statCard(String label, String value, Color col, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: VendorTheme.border),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: col.withValues(alpha: 0.12),
            child: Icon(icon, color: col, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(value, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: col)),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: VendorTheme.muted, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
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
    final kitchenName = vendor['name']?.toString() ?? 'Kitchen Profile';

    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          Container(
            padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 24, 20, 28),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF0F172A), Color(0xFF1E1B4B), Color(0xFF312E81)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
            ),
            child: Column(
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFFF97316), Color(0xFFEA580C)]),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: VendorTheme.accent.withValues(alpha: 0.4),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.storefront_rounded, color: Colors.white, size: 36),
                ),
                const SizedBox(height: 14),
                Text(
                  kitchenName,
                  style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: Colors.white),
                ),
                const SizedBox(height: 4),
                Text(
                  '${vendor['businessName'] ?? 'Elior Kitchen Partner'} • ${vendor['id'] ?? ''}',
                  style: const TextStyle(color: Color(0xFFC7D2FE), fontSize: 12.5),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _ProfileBadge(
                      label: vendor['status']?.toString() ?? 'ACTIVE',
                      color: VendorTheme.teal,
                    ),
                    const SizedBox(width: 8),
                    _ProfileBadge(
                      label: 'Cafeteria ${vendor['cafeteriaId'] ?? ''}',
                      color: VendorTheme.indigo,
                    ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Card(
                  child: Column(
                    children: [
                      _VendorInfoTile(
                        icon: Icons.person_outline_rounded,
                        color: VendorTheme.indigo,
                        label: 'Kitchen Manager',
                        value: user['name']?.toString() ?? '-',
                      ),
                      const Divider(height: 1),
                      _VendorInfoTile(
                        icon: Icons.email_outlined,
                        color: VendorTheme.navy,
                        label: 'Email Address',
                        value: vendor['email']?.toString() ?? user['email']?.toString() ?? '-',
                      ),
                      const Divider(height: 1),
                      _VendorInfoTile(
                        icon: Icons.phone_outlined,
                        color: VendorTheme.teal,
                        label: 'Contact Number',
                        value: vendor['phone']?.toString() ?? '-',
                      ),
                      const Divider(height: 1),
                      _VendorInfoTile(
                        icon: Icons.location_on_outlined,
                        color: VendorTheme.accent,
                        label: 'Assigned Cafeteria',
                        value: vendor['cafeteriaId']?.toString() ?? '-',
                      ),
                      const Divider(height: 1),
                      SwitchListTile(
                        secondary: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: VendorTheme.indigo.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.notifications_active_outlined, color: VendorTheme.indigo, size: 20),
                        ),
                        title: const Text('New Order Push & Sound Alerts', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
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
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text('Sign Out of Kitchen'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileBadge extends StatelessWidget {
  final String label;
  final Color color;
  const _ProfileBadge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.6)),
      ),
      child: Text(
        label,
        style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _VendorInfoTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String value;

  const _VendorInfoTile({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(label, style: const TextStyle(fontSize: 12, color: VendorTheme.muted)),
      subtitle: Text(value, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: VendorTheme.navy)),
    );
  }
}
