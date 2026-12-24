import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme.dart';
import '../providers/vendor_providers.dart';

class VendorDashboardScreen extends ConsumerWidget {
  final void Function(int tabIndex) onNavigateToTab;
  const VendorDashboardScreen({super.key, required this.onNavigateToTab});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(vendorAuthProvider);
    final ops = ref.watch(vendorOpsProvider);
    final vendor = auth.vendor ?? {};
    final orders = ops.orders;

    int countStatus(String status) => orders.where((o) => o['status'] == status).length;
    final todayPrefix = DateTime.now().toIso8601String().substring(0, 10);
    final todayOrders = orders.where((o) => (o['createdAt']?.toString() ?? '').startsWith(todayPrefix)).toList();
    final todaySales = todayOrders
        .where((o) => o['paymentStatus'] == 'SUCCESS' && !['REJECTED', 'CANCELLED'].contains(o['status']))
        .fold<double>(0, (s, o) => s + ((o['totalAmount'] as num?)?.toDouble() ?? 0));

    final lowStockCount = ops.inventory.where((i) => i['isLowStock'] == true || ((i['stock'] as num?) ?? 0) == 0).length;

    final kpis = [
      ('Total Today', '${todayOrders.length}', VendorTheme.navy, Icons.receipt_long_rounded, 'ACTIVE'),
      ('New Orders', '${countStatus('NEW')}', VendorTheme.accent, Icons.notifications_active_rounded, 'NEW'),
      ('Accepted', '${countStatus('ACCEPTED')}', VendorTheme.indigo, Icons.thumb_up_rounded, 'ACTIVE'),
      ('Preparing', '${countStatus('PREPARING')}', VendorTheme.warning, Icons.soup_kitchen_rounded, 'ACTIVE'),
      ('Ready Pickup', '${countStatus('READY FOR PICKUP')}', VendorTheme.teal, Icons.takeout_dining_rounded, 'ACTIVE'),
      ('Completed', '${countStatus('COMPLETED')}', VendorTheme.teal, Icons.check_circle_rounded, 'HISTORY'),
      ('Rejected', '${countStatus('REJECTED')}', VendorTheme.danger, Icons.cancel_rounded, 'HISTORY'),
      ("Today's Sales", '₹${todaySales.toStringAsFixed(0)}', VendorTheme.indigo, Icons.payments_rounded, 'HISTORY'),
    ];

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () => ref.read(vendorOpsProvider.notifier).refreshAll(),
        child: CustomScrollView(
          slivers: [
            // Kitchen Executive Header
            SliverToBoxAdapter(
              child: Container(
                padding: EdgeInsets.fromLTRB(18, MediaQuery.of(context).padding.top + 14, 18, 22),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [VendorTheme.navy, VendorTheme.navySoft],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.vertical(bottom: Radius.circular(26)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(colors: [Color(0xFF6366F1), Color(0xFF4F46E5)]),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(Icons.storefront_rounded, color: Colors.white),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(vendor['name']?.toString() ?? 'Kitchen Dashboard',
                                  style: const TextStyle(color: Colors.white, fontSize: 18.5, fontWeight: FontWeight.w800)),
                              Text('${vendor['id'] ?? ''} • Cafeteria ${vendor['cafeteriaId'] ?? ''}',
                                  style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12)),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Refresh Live Data',
                          onPressed: () => ref.read(vendorOpsProvider.notifier).refreshAll(),
                          icon: const Icon(Icons.refresh_rounded, color: Colors.white70),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: VendorTheme.teal.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: VendorTheme.teal),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.circle, color: Color(0xFF2DD4BF), size: 8),
                              SizedBox(width: 5),
                              Text('LIVE', style: TextStyle(color: Color(0xFF2DD4BF), fontSize: 10.5, fontWeight: FontWeight.w800)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    // Quick Actions Bar
                    Row(
                      children: [
                        _QuickActionChip(
                          icon: Icons.notifications_active_outlined,
                          label: 'New (${countStatus('NEW')})',
                          color: VendorTheme.accent,
                          onTap: () {
                            ref.read(vendorOrderFilterProvider.notifier).state = 'NEW';
                            onNavigateToTab(1);
                          },
                        ),
                        const SizedBox(width: 8),
                        _QuickActionChip(
                          icon: Icons.fastfood_outlined,
                          label: 'Menu (${ops.foodItems.length})',
                          color: VendorTheme.indigo,
                          onTap: () => onNavigateToTab(2),
                        ),
                        const SizedBox(width: 8),
                        _QuickActionChip(
                          icon: Icons.inventory_2_outlined,
                          label: 'Low Stock ($lowStockCount)',
                          color: lowStockCount > 0 ? VendorTheme.danger : VendorTheme.teal,
                          onTap: () => onNavigateToTab(2),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  if (lowStockCount > 0) ...[
                    InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => onNavigateToTab(2),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFFECACA)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.warning_amber_rounded, color: VendorTheme.danger),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                '$lowStockCount menu item(s) are low or out of stock. Tap to restock.',
                                style: const TextStyle(color: VendorTheme.danger, fontWeight: FontWeight.w700, fontSize: 12.5),
                              ),
                            ),
                            const Icon(Icons.chevron_right, color: VendorTheme.danger),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],

                  const Text('Today’s Kitchen Metrics',
                      style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: VendorTheme.navy)),
                  const SizedBox(height: 10),

                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 2.05,
                    ),
                    itemCount: kpis.length,
                    itemBuilder: (_, idx) {
                      final (label, val, col, icon, filterKey) = kpis[idx];
                      return InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () {
                          ref.read(vendorOrderFilterProvider.notifier).state = filterKey;
                          onNavigateToTab(1);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
                                    Text(val, style: TextStyle(fontSize: 18.5, fontWeight: FontWeight.w900, color: col)),
                                    Text(label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 11, color: VendorTheme.muted, fontWeight: FontWeight.w600)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Incoming & Active Orders',
                          style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: VendorTheme.navy)),
                      TextButton(onPressed: () => onNavigateToTab(1), child: const Text('Full Queue →')),
                    ],
                  ),
                  if (orders.where((o) => !['COMPLETED', 'REJECTED', 'CANCELLED'].contains(o['status'])).isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            const Icon(Icons.check_circle_outline, size: 40, color: VendorTheme.teal),
                            const SizedBox(height: 8),
                            const Text('All caught up!', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                            const SizedBox(height: 4),
                            const Text('New paid employee orders will appear here in real time.',
                                textAlign: TextAlign.center, style: TextStyle(color: VendorTheme.muted, fontSize: 12.5)),
                          ],
                        ),
                      ),
                    )
                  else
                    ...orders
                        .where((o) => !['COMPLETED', 'REJECTED', 'CANCELLED'].contains(o['status']))
                        .take(5)
                        .map((o) => _VendorOrderCard(order: o)),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionChip({required this.icon, required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
          ),
          child: Column(
            children: [
              Icon(icon, color: color, size: 18),
              const SizedBox(height: 4),
              Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      ),
    );
  }
}

class VendorOrdersScreen extends ConsumerStatefulWidget {
  const VendorOrdersScreen({super.key});

  @override
  ConsumerState<VendorOrdersScreen> createState() => _VendorOrdersScreenState();
}

class _VendorOrdersScreenState extends ConsumerState<VendorOrdersScreen> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final ops = ref.watch(vendorOpsProvider);
    final filter = ref.watch(vendorOrderFilterProvider);

    final filtered = ops.orders.where((o) {
      final st = o['status'];
      final matchesTab = switch (filter) {
        'NEW' => st == 'NEW',
        'ACTIVE' => ['NEW', 'ACCEPTED', 'PREPARING', 'READY FOR PICKUP'].contains(st),
        _ => ['COMPLETED', 'REJECTED', 'CANCELLED'].contains(st),
      };
      if (!matchesTab) return false;
      if (_search.trim().isEmpty) return true;
      final q = _search.trim().toLowerCase();
      return o['id'].toString().toLowerCase().contains(q) ||
          (o['employeeName']?.toString() ?? '').toLowerCase().contains(q) ||
          (o['employeeId']?.toString() ?? '').toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kitchen Order Queue'),
        actions: [
          IconButton(onPressed: () => ref.read(vendorOpsProvider.notifier).refreshAll(), icon: const Icon(Icons.refresh)),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search by Order ID, Employee name or ID...',
                prefixIcon: Icon(Icons.search_rounded),
              ),
              onChanged: (v) => setState(() => _search = v),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'NEW', label: Text('New')),
                ButtonSegment(value: 'ACTIVE', label: Text('In Kitchen')),
                ButtonSegment(value: 'HISTORY', label: Text('History')),
              ],
              selected: {filter},
              onSelectionChanged: (s) => ref.read(vendorOrderFilterProvider.notifier).state = s.first,
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? const Center(child: Text('No orders match this filter.', style: TextStyle(color: VendorTheme.muted)))
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: filtered.length,
                    itemBuilder: (_, idx) => _VendorOrderCard(order: filtered[idx]),
                  ),
          ),
        ],
      ),
    );
  }
}

class _VendorOrderCard extends ConsumerWidget {
  final Map<String, dynamic> order;
  const _VendorOrderCard({required this.order});

  Color _statusColor(String status) {
    return switch (status) {
      'NEW' => VendorTheme.accent,
      'ACCEPTED' => VendorTheme.indigo,
      'PREPARING' => VendorTheme.warning,
      'READY FOR PICKUP' || 'COMPLETED' => VendorTheme.teal,
      _ => VendorTheme.danger,
    };
  }

  void _showTimeline(BuildContext context) {
    final history = List<Map<String, dynamic>>.from(order['statusHistory'] ?? []);
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => ListView(
        padding: const EdgeInsets.all(18),
        shrinkWrap: true,
        children: [
          Text('Order ${order['id']} Timeline', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          ...history.map((h) => ListTile(
                dense: true,
                leading: const Icon(Icons.check_circle, color: VendorTheme.teal, size: 18),
                title: Text(h['status'].toString(), style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('${h['note'] ?? ''}\n${h['timestamp']}'),
              )),
        ],
      ),
    );
  }

  Future<void> _rejectWithReason(BuildContext context, WidgetRef ref) async {
    final ctrl = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Reject Order ${order['id']}'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            labelText: 'Rejection Reason (mandatory)',
            hintText: 'e.g., Item out of stock, kitchen closed',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: VendorTheme.danger),
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Confirm Reject'),
          ),
        ],
      ),
    );
    if (reason != null && reason.isNotEmpty) {
      final err = await ref.read(vendorOpsProvider.notifier).rejectOrder(order['id'].toString(), reason);
      if (context.mounted && err != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      }
    }
  }

  Future<void> _completeWithOtp(BuildContext context, WidgetRef ref) async {
    final ctrl = TextEditingController();
    final otp = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Handover Order ${order['id']}'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: 'Employee Pickup OTP (Expected: ${order['pickupOtp']})',
            hintText: 'Enter 4-digit OTP or leave blank',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: VendorTheme.teal),
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Complete Handover'),
          ),
        ],
      ),
    );
    if (otp != null) {
      final err = await ref
          .read(vendorOpsProvider.notifier)
          .updateOrderStatus(order['id'].toString(), 'COMPLETED', pickupOtp: otp);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err ?? 'Order completed!')));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = order['status'].toString();
    final statusCol = _statusColor(status);
    final items = List<Map<String, dynamic>>.from(order['items'] ?? []);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: VendorTheme.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            color: statusCol.withValues(alpha: 0.08),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Text(order['id'].toString(), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: VendorTheme.navy)),
                    const SizedBox(width: 8),
                    Text('• Slot ${order['pickupSlot']}', style: const TextStyle(fontSize: 12, color: VendorTheme.muted, fontWeight: FontWeight.w600)),
                  ],
                ),
                Row(
                  children: [
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Status Timeline',
                      onPressed: () => _showTimeline(context),
                      icon: const Icon(Icons.timeline_rounded, size: 18, color: VendorTheme.muted),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: statusCol, borderRadius: BorderRadius.circular(20)),
                      child: Text(status, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 10.5)),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.person_outline, size: 16, color: VendorTheme.muted),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '${order['employeeName']} (${order['employeeId']}) • ${order['department']}',
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: VendorTheme.navy),
                      ),
                    ),
                  ],
                ),
                const Divider(height: 18),
                ...items.map((i) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(color: VendorTheme.indigoLight, borderRadius: BorderRadius.circular(6)),
                            child: Text('${i['quantity']}x', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: VendorTheme.indigo)),
                          ),
                          const SizedBox(width: 8),
                          Expanded(child: Text(i['name'].toString(), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5))),
                          Text('₹${i['lineTotal']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                        ],
                      ),
                    )),
                if ((order['specialInstructions'] ?? '').toString().isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: VendorTheme.accentLight, borderRadius: BorderRadius.circular(8)),
                    child: Text('Note: ${order['specialInstructions']}',
                        style: const TextStyle(fontSize: 12, color: VendorTheme.accent, fontWeight: FontWeight.w700)),
                  ),
                ],
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Total: ₹${order['totalAmount']} (${order['paymentStatus']})',
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: VendorTheme.bg, borderRadius: BorderRadius.circular(6), border: Border.all(color: VendorTheme.border)),
                      child: Text('OTP: ${order['pickupOtp']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: VendorTheme.navy)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (status == 'NEW')
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: VendorTheme.danger,
                            side: const BorderSide(color: VendorTheme.danger),
                            padding: const EdgeInsets.symmetric(vertical: 13),
                          ),
                          onPressed: () => _rejectWithReason(context, ref),
                          child: const Text('Reject'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton(
                          onPressed: () async {
                            final err = await ref.read(vendorOpsProvider.notifier).acceptOrder(order['id'].toString());
                            if (context.mounted && err != null) {
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
                            }
                          },
                          child: const Text('Accept Order'),
                        ),
                      ),
                    ],
                  ),
                if (status == 'ACCEPTED')
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: VendorTheme.warning),
                      onPressed: () => ref.read(vendorOpsProvider.notifier).updateOrderStatus(order['id'].toString(), 'PREPARING'),
                      child: const Text('Start Preparation'),
                    ),
                  ),
                if (status == 'PREPARING')
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: VendorTheme.teal),
                      onPressed: () =>
                          ref.read(vendorOpsProvider.notifier).updateOrderStatus(order['id'].toString(), 'READY FOR PICKUP'),
                      child: const Text('Mark Ready for Pickup'),
                    ),
                  ),
                if (status == 'READY FOR PICKUP')
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: VendorTheme.navy),
                      onPressed: () => _completeWithOtp(context, ref),
                      child: const Text('Verify OTP & Complete Handover'),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
