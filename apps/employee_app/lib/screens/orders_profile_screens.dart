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
    final activeCount = ordersState.activeOrders.length;
    final pastCount = ordersState.pastOrders.length;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        body: Column(
          children: [
            Container(
              padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 14, 14, 0),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [PlatosTheme.navy, PlatosTheme.navySoft],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(22)),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'My Orders',
                              style: TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w800),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Track live preparation & pickup passes',
                              style: TextStyle(color: Colors.white70, fontSize: 12.5),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => ref.read(ordersProvider.notifier).fetchOrders(),
                        icon: const Icon(Icons.refresh_rounded, color: Colors.white),
                        tooltip: 'Refresh orders',
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TabBar(
                    dividerColor: Colors.transparent,
                    indicatorColor: PlatosTheme.accent,
                    indicatorWeight: 3,
                    labelColor: Colors.white,
                    unselectedLabelColor: Colors.white60,
                    labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                    tabs: [
                      Tab(text: 'Active ($activeCount)'),
                      Tab(text: 'History ($pastCount)'),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: ordersState.loading && ordersState.orders.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : TabBarView(
                      children: [
                        _OrderList(
                          orders: ordersState.activeOrders,
                          emptyTitle: 'No active orders right now',
                          emptySubtitle: 'Hungry? Browse today’s cafeteria menu and place an order.',
                          isActiveTab: true,
                        ),
                        _OrderList(
                          orders: ordersState.pastOrders,
                          emptyTitle: 'No past orders yet',
                          emptySubtitle: 'Your completed and cancelled orders will appear here.',
                          isActiveTab: false,
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrderList extends StatelessWidget {
  final List<Map<String, dynamic>> orders;
  final String emptyTitle;
  final String emptySubtitle;
  final bool isActiveTab;

  const _OrderList({
    required this.orders,
    required this.emptyTitle,
    required this.emptySubtitle,
    required this.isActiveTab,
  });

  @override
  Widget build(BuildContext context) {
    if (orders.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: PlatosTheme.accent.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.receipt_long_rounded, size: 40, color: PlatosTheme.accent),
              ),
              const SizedBox(height: 14),
              Text(emptyTitle, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              const SizedBox(height: 6),
              Text(
                emptySubtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(color: PlatosTheme.muted, fontSize: 13),
              ),
              if (isActiveTab) ...[
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () => context.go('/home'),
                  icon: const Icon(Icons.restaurant_menu_rounded, size: 18),
                  label: const Text('Browse Menu'),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: orders.length,
      itemBuilder: (_, idx) {
        final o = orders[idx];
        final items = List<Map<String, dynamic>>.from(o['items'] ?? []);
        final itemSummary = items.map((i) => '${i['quantity']}× ${i['name']}').join(', ');

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => context.push('/orders/${o['id']}'),
            child: Padding(
              padding: const EdgeInsets.all(15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: PlatosTheme.navy.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.storefront_rounded, size: 18, color: PlatosTheme.navy),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              o['vendorName']?.toString() ?? 'Cafeteria Vendor',
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                            ),
                            Text(
                              '${o['id']} • ${o['cafeteriaName'] ?? ''}',
                              style: const TextStyle(color: PlatosTheme.muted, fontSize: 11.5),
                            ),
                          ],
                        ),
                      ),
                      OrderStatusBadge(status: o['status'].toString()),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    itemSummary,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, color: PlatosTheme.navy),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: PlatosTheme.bg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.schedule_rounded, size: 14, color: PlatosTheme.muted),
                            const SizedBox(width: 4),
                            Text(
                              'Slot ${o['pickupSlot'] ?? '-'}',
                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            Text(
                              '₹${o['totalAmount']}',
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                            ),
                            if (isActiveTab && o['pickupOtp'] != null) ...[
                              const SizedBox(width: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: PlatosTheme.accent.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  'OTP ${o['pickupOtp']}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 11.5,
                                    color: PlatosTheme.accent,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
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

  static const _progressSteps = ['NEW', 'ACCEPTED', 'PREPARING', 'READY_FOR_PICKUP', 'COMPLETED'];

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

    final status = order['status'].toString();
    final history = List<Map<String, dynamic>>.from(order['statusHistory'] ?? []);
    final items = List<Map<String, dynamic>>.from(order['items'] ?? []);
    final bool canCancel = ['NEW', 'PAYMENT_PENDING'].contains(status);
    final bool isTerminalError = status == 'REJECTED' || status == 'CANCELLED';
    final int currentStepIndex = _progressSteps.indexOf(status);

    return Scaffold(
      appBar: AppBar(
        title: Text('Order ${order['id']}'),
        backgroundColor: PlatosTheme.navy,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Pickup Pass Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [PlatosTheme.navy, PlatosTheme.navySoft],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: PlatosTheme.navy.withValues(alpha: 0.2),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'PICKUP PASS OTP',
                      style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1),
                    ),
                    OrderStatusBadge(status: status),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '${order['pickupOtp'] ?? '----'}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 34,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 6,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(Icons.location_on_outlined, color: Colors.white70, size: 15),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        '${order['cafeteriaName'] ?? ''} • ${order['vendorName'] ?? ''}',
                        style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.schedule_rounded, color: Colors.white70, size: 15),
                    const SizedBox(width: 4),
                    Text(
                      'Pickup Slot: ${order['pickupSlot'] ?? '-'} • Payment: ${order['paymentStatus'] ?? 'SUCCESS'}',
                      style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                    ),
                  ],
                ),
              ],
            ),
          ),

          if (order['rejectionReason'] != null) ...[
            const SizedBox(height: 12),
            Card(
              color: const Color(0xFFFEF2F2),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline_rounded, color: PlatosTheme.danger),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Reason: ${order['rejectionReason']}',
                        style: const TextStyle(color: PlatosTheme.danger, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],

          // Visual Progress Stepper
          if (!isTerminalError) ...[
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Order Progress', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
                    const SizedBox(height: 14),
                    Row(
                      children: List.generate(_progressSteps.length, (i) {
                        final reached = currentStepIndex >= i;
                        final label = _progressSteps[i]
                            .replaceAll('READY_FOR_PICKUP', 'Ready')
                            .replaceAll('_', ' ');
                        final shortLabel = label[0] + label.substring(1).toLowerCase();
                        return Expanded(
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Container(
                                      height: 3,
                                      color: i == 0
                                          ? Colors.transparent
                                          : (reached ? PlatosTheme.teal : PlatosTheme.border),
                                    ),
                                  ),
                                  Container(
                                    width: 22,
                                    height: 22,
                                    decoration: BoxDecoration(
                                      color: reached ? PlatosTheme.teal : PlatosTheme.bg,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: reached ? PlatosTheme.teal : PlatosTheme.border,
                                        width: 2,
                                      ),
                                    ),
                                    child: reached
                                        ? const Icon(Icons.check, size: 13, color: Colors.white)
                                        : null,
                                  ),
                                  Expanded(
                                    child: Container(
                                      height: 3,
                                      color: i == _progressSteps.length - 1
                                          ? Colors.transparent
                                          : (currentStepIndex > i ? PlatosTheme.teal : PlatosTheme.border),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                shortLabel,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: reached ? FontWeight.w700 : FontWeight.w500,
                                  color: reached ? PlatosTheme.navy : PlatosTheme.muted,
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ),
                  ],
                ),
              ),
            ),
          ],

          const SizedBox(height: 14),
          // Receipt Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Order Receipt', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                  const Divider(height: 20),
                  ...items.map((i) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                '${i['quantity']}× ${i['name']}',
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ),
                            Text('₹${i['lineTotal']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                          ],
                        ),
                      )),
                  const Divider(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Total Paid (incl. tax)', style: TextStyle(fontWeight: FontWeight.w800)),
                      Text(
                        '₹${order['totalAmount']}',
                        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17, color: PlatosTheme.navy),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),
          // Timeline Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Live Status History', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                  const SizedBox(height: 12),
                  ...history.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final h = entry.value;
                    final isLast = idx == history.length - 1;
                    return IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Column(
                            children: [
                              Container(
                                width: 12,
                                height: 12,
                                margin: const EdgeInsets.only(top: 4),
                                decoration: BoxDecoration(
                                  color: isLast ? PlatosTheme.accent : PlatosTheme.teal,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              if (!isLast)
                                Expanded(
                                  child: Container(
                                    width: 2,
                                    color: PlatosTheme.border,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(h['status'].toString(), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                                  if ((h['note'] ?? '').toString().isNotEmpty)
                                    Text(h['note'].toString(), style: const TextStyle(fontSize: 12.5, color: PlatosTheme.navy)),
                                  Text(
                                    h['timestamp']?.toString() ?? '',
                                    style: const TextStyle(fontSize: 11, color: PlatosTheme.muted),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),
          if (order['paymentStatus'] == 'PENDING')
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: ElevatedButton.icon(
                onPressed: () => ref.read(ordersProvider.notifier).completePendingPayment(order['id'].toString()),
                icon: const Icon(Icons.payment_rounded),
                label: const Text('Complete Pending Payment'),
              ),
            ),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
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
                  icon: const Icon(Icons.replay_rounded, size: 18),
                  label: const Text('Reorder Items'),
                ),
              ),
              if (canCancel) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: PlatosTheme.danger),
                    onPressed: () async {
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Cancel Order?'),
                          content: const Text('Are you sure you want to cancel this order?'),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Keep Order')),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(backgroundColor: PlatosTheme.danger),
                              onPressed: () => Navigator.pop(ctx, true),
                              child: const Text('Cancel Order'),
                            ),
                          ],
                        ),
                      );
                      if (confirm != true) return;
                      final err = await ref.read(ordersProvider.notifier).cancelOrder(order['id'].toString());
                      if (context.mounted && err != null) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
                      }
                    },
                    icon: const Icon(Icons.close_rounded, size: 18),
                    label: const Text('Cancel Order'),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 24),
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
    final name = user['name']?.toString() ?? 'Employee';
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'E';

    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(20, 56, 20, 28),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [PlatosTheme.navy, PlatosTheme.navySoft],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
            ),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 38,
                  backgroundColor: PlatosTheme.accent,
                  child: Text(
                    initial,
                    style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  name,
                  style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${user['employeeId'] ?? 'EMP'} • ${user['role'] ?? 'EMPLOYEE'}',
                    style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                  ),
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
                      _ProfileTile(
                        icon: Icons.email_outlined,
                        color: PlatosTheme.navy,
                        label: 'Email',
                        value: user['email']?.toString() ?? '-',
                      ),
                      const Divider(height: 1),
                      _ProfileTile(
                        icon: Icons.work_outline_rounded,
                        color: PlatosTheme.teal,
                        label: 'Department',
                        value: user['department']?.toString() ?? '-',
                      ),
                      const Divider(height: 1),
                      _ProfileTile(
                        icon: Icons.location_on_outlined,
                        color: PlatosTheme.accent,
                        label: 'Office Location',
                        value: user['officeLocation']?.toString() ?? '-',
                      ),
                      const Divider(height: 1),
                      _ProfileTile(
                        icon: Icons.phone_outlined,
                        color: const Color(0xFF7C3AED),
                        label: 'Contact',
                        value: user['phone']?.toString() ?? '-',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(backgroundColor: PlatosTheme.navy),
                  onPressed: () => ref.read(authProvider.notifier).logout(),
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text('Sign Out'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String value;

  const _ProfileTile({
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
      title: Text(label, style: const TextStyle(fontSize: 12, color: PlatosTheme.muted)),
      subtitle: Text(value, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: PlatosTheme.navy)),
    );
  }
}
