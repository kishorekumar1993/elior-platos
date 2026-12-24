import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme.dart';
import '../providers/vendor_providers.dart';

class VendorDashboardScreen extends ConsumerWidget {
  final VoidCallback onNavigateToOrders;
  const VendorDashboardScreen({super.key, required this.onNavigateToOrders});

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

    final kpis = [
      ('Today Orders', '${todayOrders.length}', VendorTheme.navy),
      ('New Orders', '${countStatus('NEW')}', VendorTheme.accent),
      ('Accepted', '${countStatus('ACCEPTED')}', VendorTheme.indigo),
      ('Preparing', '${countStatus('PREPARING')}', VendorTheme.warning),
      ('Ready Pickup', '${countStatus('READY FOR PICKUP')}', VendorTheme.teal),
      ('Completed', '${countStatus('COMPLETED')}', VendorTheme.teal),
      ('Rejected', '${countStatus('REJECTED')}', VendorTheme.danger),
      ('Today Sales', '₹${todaySales.toStringAsFixed(0)}', VendorTheme.indigo),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(vendor['name']?.toString() ?? 'Kitchen Dashboard', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            Text('${vendor['id'] ?? ''} • Live Order Monitor', style: const TextStyle(fontSize: 11.5, color: VendorTheme.muted)),
          ],
        ),
        actions: [
          IconButton(onPressed: () => ref.read(vendorOpsProvider.notifier).refreshAll(), icon: const Icon(Icons.refresh)),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.read(vendorOpsProvider.notifier).refreshAll(),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.85,
              ),
              itemCount: kpis.length,
              itemBuilder: (_, idx) {
                final (label, val, col) = kpis[idx];
                return InkWell(
                  onTap: onNavigateToOrders,
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(label, style: const TextStyle(fontSize: 12, color: VendorTheme.muted, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 6),
                          Text(val, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: col)),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Orders Awaiting Action', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                TextButton(onPressed: onNavigateToOrders, child: const Text('Manage Queue')),
              ],
            ),
            ...orders
                .where((o) => !['COMPLETED', 'REJECTED', 'CANCELLED'].contains(o['status']))
                .take(5)
                .map((o) => _VendorOrderCard(order: o)),
          ],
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
  String _filter = 'ACTIVE';

  @override
  Widget build(BuildContext context) {
    final ops = ref.watch(vendorOpsProvider);
    final filtered = ops.orders.where((o) {
      final st = o['status'];
      if (_filter == 'NEW') return st == 'NEW';
      if (_filter == 'ACTIVE') return ['NEW', 'ACCEPTED', 'PREPARING', 'READY FOR PICKUP'].contains(st);
      return ['COMPLETED', 'REJECTED', 'CANCELLED'].contains(st);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Order Queue'),
        actions: [
          IconButton(onPressed: () => ref.read(vendorOpsProvider.notifier).refreshAll(), icon: const Icon(Icons.refresh)),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'NEW', label: Text('New')),
                ButtonSegment(value: 'ACTIVE', label: Text('In Kitchen')),
                ButtonSegment(value: 'HISTORY', label: Text('History')),
              ],
              selected: {_filter},
              onSelectionChanged: (s) => setState(() => _filter = s.first),
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? const Center(child: Text('No orders in this queue.', style: TextStyle(color: VendorTheme.muted)))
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
            hintText: 'Enter 4-digit OTP or leave blank to confirm manually',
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
    final items = List<Map<String, dynamic>>.from(order['items'] ?? []);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('${order['id']} • ${order['employeeName']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: const Color(0xFFEEF2FF), borderRadius: BorderRadius.circular(20)),
                  child: Text(status, style: const TextStyle(color: VendorTheme.indigo, fontWeight: FontWeight.w700, fontSize: 11)),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'ID: ${order['employeeId']} • Dept: ${order['department']} • Slot: ${order['pickupSlot']}',
              style: const TextStyle(fontSize: 12, color: VendorTheme.muted),
            ),
            const Divider(height: 16),
            ...items.map((i) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('${i['quantity']}x ${i['name']}', style: const TextStyle(fontWeight: FontWeight.w600)),
                      Text('₹${i['lineTotal']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                    ],
                  ),
                )),
            if ((order['specialInstructions'] ?? '').toString().isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('Note: ${order['specialInstructions']}',
                    style: const TextStyle(fontSize: 12, color: VendorTheme.accent, fontWeight: FontWeight.w600)),
              ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Total: ₹${order['totalAmount']} • Pay: ${order['paymentStatus']}',
                    style: const TextStyle(fontWeight: FontWeight.w800)),
                Text('OTP: ${order['pickupOtp']}', style: const TextStyle(fontWeight: FontWeight.w700, color: VendorTheme.muted)),
              ],
            ),
            const SizedBox(height: 12),
            if (status == 'NEW')
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(foregroundColor: VendorTheme.danger),
                      onPressed: () => _rejectWithReason(context, ref),
                      child: const Text('Reject'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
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
    );
  }
}
