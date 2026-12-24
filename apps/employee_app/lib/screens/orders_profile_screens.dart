import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/theme.dart';
import '../providers/app_providers.dart';
import '../widgets/common_widgets.dart';

class OrdersScreen extends ConsumerWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersState = ref.watch(ordersProvider);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('My Orders'),
          actions: [
            IconButton(
              onPressed: () => ref.read(ordersProvider.notifier).fetchOrders(),
              icon: const Icon(Icons.refresh),
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Active Orders'),
              Tab(text: 'Order History'),
            ],
          ),
        ),
        body: ordersState.loading && ordersState.orders.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                children: [
                  _OrderList(orders: ordersState.activeOrders, emptyMsg: 'No active orders right now.'),
                  _OrderList(orders: ordersState.pastOrders, emptyMsg: 'No past orders yet.'),
                ],
              ),
      ),
    );
  }
}

class _OrderList extends StatelessWidget {
  final List<Map<String, dynamic>> orders;
  final String emptyMsg;
  const _OrderList({required this.orders, required this.emptyMsg});

  @override
  Widget build(BuildContext context) {
    if (orders.isEmpty) {
      return Center(child: Text(emptyMsg, style: const TextStyle(color: PlatosTheme.muted)));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: orders.length,
      itemBuilder: (_, idx) {
        final o = orders[idx];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => context.push('/orders/${o['id']}'),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('${o['id']} • ${o['vendorName']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                      OrderStatusBadge(status: o['status'].toString()),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    (o['items'] as List).map((i) => '${i['quantity']}x ${i['name']}').join(', '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, color: PlatosTheme.muted),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Total: ₹${o['totalAmount']} • Slot ${o['pickupSlot']}',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                      Text('OTP: ${o['pickupOtp']}',
                          style: const TextStyle(fontWeight: FontWeight.w800, color: PlatosTheme.accent)),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class OrderDetailScreen extends ConsumerWidget {
  final String orderId;
  const OrderDetailScreen({super.key, required this.orderId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersState = ref.watch(ordersProvider);
    final order = ordersState.orders.firstWhere(
      (o) => o['id'] == orderId,
      orElse: () => <String, dynamic>{},
    );

    if (order.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text('Order $orderId')),
        body: const Center(child: Text('Order not found')),
      );
    }

    final history = List<Map<String, dynamic>>.from(order['statusHistory'] ?? []);
    final items = List<Map<String, dynamic>>.from(order['items'] ?? []);
    final bool canCancel = ['NEW', 'PAYMENT_PENDING'].contains(order['status']);

    return Scaffold(
      appBar: AppBar(title: Text('Order ${order['id']}')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: PlatosTheme.navy,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('PICKUP PASS OTP', style: TextStyle(color: Colors.white70, fontSize: 11)),
                      Text(
                        '${order['pickupOtp']}',
                        style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: 4),
                      ),
                      Text(order['cafeteriaName'].toString(), style: const TextStyle(color: Colors.white70, fontSize: 12)),
                    ],
                  ),
                  OrderStatusBadge(status: order['status'].toString()),
                ],
              ),
            ),
          ),
          if (order['rejectionReason'] != null) ...[
            const SizedBox(height: 10),
            Card(
              color: const Color(0xFFFEF2F2),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text('Note: ${order['rejectionReason']}', style: const TextStyle(color: PlatosTheme.danger)),
              ),
            ),
          ],
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Order Items', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                  const Divider(),
                  ...items.map((i) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(child: Text('${i['quantity']}x ${i['name']}')),
                            Text('₹${i['lineTotal']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                          ],
                        ),
                      )),
                  const Divider(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Total (incl. tax)', style: TextStyle(fontWeight: FontWeight.w800)),
                      Text('₹${order['totalAmount']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Live Status History', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                  const SizedBox(height: 10),
                  ...history.map((h) => ListTile(
                        dense: true,
                        leading: const Icon(Icons.check_circle, color: PlatosTheme.teal, size: 18),
                        title: Text(h['status'].toString(), style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text('${h['note'] ?? ''}\n${h['timestamp']}'),
                      )),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (order['paymentStatus'] == 'PENDING')
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: ElevatedButton(
                onPressed: () => ref.read(ordersProvider.notifier).completePendingPayment(order['id'].toString()),
                child: const Text('Complete Pending Payment'),
              ),
            ),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () async {
                    await ref.read(cartProvider.notifier).clearCart();
                    for (final i in items) {
                      await ref.read(cartProvider.notifier).addItem(
                            foodItemId: i['foodItemId'].toString(),
                            quantity: (i['quantity'] as num).toInt(),
                          );
                    }
                    if (context.mounted) context.go('/cart');
                  },
                  child: const Text('Reorder Items'),
                ),
              ),
              if (canCancel) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: PlatosTheme.danger),
                    onPressed: () async {
                      final err = await ref.read(ordersProvider.notifier).cancelOrder(order['id'].toString());
                      if (context.mounted && err != null) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
                      }
                    },
                    child: const Text('Cancel Order'),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).user ?? {};
    return Scaffold(
      appBar: AppBar(title: const Text('Employee Profile')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 34,
                    backgroundColor: PlatosTheme.accent,
                    child: Text(
                      (user['name']?.toString().isNotEmpty == true) ? user['name'].toString()[0] : 'E',
                      style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(user['name']?.toString() ?? '', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  Text('${user['employeeId'] ?? ''} • ${user['role'] ?? ''}',
                      style: const TextStyle(color: PlatosTheme.muted)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                ListTile(leading: const Icon(Icons.email_outlined), title: const Text('Email'), subtitle: Text(user['email']?.toString() ?? '')),
                const Divider(height: 1),
                ListTile(leading: const Icon(Icons.work_outline), title: const Text('Department'), subtitle: Text(user['department']?.toString() ?? '')),
                const Divider(height: 1),
                ListTile(leading: const Icon(Icons.location_on_outlined), title: const Text('Office Location'), subtitle: Text(user['officeLocation']?.toString() ?? '')),
                const Divider(height: 1),
                ListTile(leading: const Icon(Icons.phone_outlined), title: const Text('Contact'), subtitle: Text(user['phone']?.toString() ?? '')),
              ],
            ),
          ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(backgroundColor: PlatosTheme.navy),
            onPressed: () => ref.read(authProvider.notifier).logout(),
            icon: const Icon(Icons.logout),
            label: const Text('Sign Out'),
          ),
        ],
      ),
    );
  }
}
