import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme.dart';
import '../providers/vendor_providers.dart';

class VendorDashboardScreen extends ConsumerWidget {
  final void Function(int tabIndex) onNavigateToTab;
  const VendorDashboardScreen({super.key, required this.onNavigateToTab});

  void _showNotificationsSheet(BuildContext context, WidgetRef ref) {
    final notifs = ref.read(vendorOpsProvider).notifications;
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => ListView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
        shrinkWrap: true,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Kitchen Alerts & Notifications', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              TextButton(
                onPressed: () {
                  ref.read(vendorOpsProvider.notifier).refreshAll();
                  Navigator.pop(ctx);
                },
                child: const Text('Refresh'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (notifs.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: Text('No kitchen alerts yet.', style: TextStyle(color: VendorTheme.muted)),
              ),
            )
          else
            ...notifs.take(15).map((n) {
              final unread = n['isRead'] != true;
              return ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                leading: CircleAvatar(
                  radius: 18,
                  backgroundColor: unread ? VendorTheme.accentLight : VendorTheme.bg,
                  child: Icon(
                    Icons.notifications_active_rounded,
                    size: 18,
                    color: unread ? VendorTheme.accent : VendorTheme.muted,
                  ),
                ),
                title: Text(
                  n['title']?.toString() ?? 'Kitchen Alert',
                  style: TextStyle(fontWeight: unread ? FontWeight.w800 : FontWeight.w600, fontSize: 13.5),
                ),
                subtitle: Text(n['body']?.toString() ?? '', style: const TextStyle(fontSize: 12, color: VendorTheme.muted)),
                onTap: () {
                  if (n['id'] != null) {
                    ref.read(vendorOpsProvider.notifier).markNotificationRead(n['id'].toString());
                  }
                  Navigator.pop(ctx);
                  onNavigateToTab(1);
                },
              );
            }),
        ],
      ),
    );
  }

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

    final activeOrders = orders.where((o) => !['COMPLETED', 'REJECTED', 'CANCELLED'].contains(o['status'])).toList();
    final lowStockCount = ops.inventory.where((i) => i['isLowStock'] == true || ((i['stock'] as num?) ?? 0) == 0).length;

    final pipelineStages = [
      ('New', countStatus('NEW'), VendorTheme.accent, Icons.notifications_active_rounded, 'NEW'),
      ('Accepted', countStatus('ACCEPTED'), VendorTheme.indigo, Icons.thumb_up_rounded, 'ACTIVE'),
      ('Preparing', countStatus('PREPARING'), VendorTheme.warning, Icons.soup_kitchen_rounded, 'ACTIVE'),
      ('Ready', countStatus('READY FOR PICKUP'), VendorTheme.teal, Icons.takeout_dining_rounded, 'ACTIVE'),
    ];

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () => ref.read(vendorOpsProvider.notifier).refreshAll(),
        child: CustomScrollView(
          slivers: [
            // Kitchen Command Hero Header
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
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(colors: [Color(0xFFF97316), Color(0xFFEA580C)]),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(Icons.soup_kitchen_rounded, color: Colors.white),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                vendor['name']?.toString() ?? 'Kitchen Command',
                                style: const TextStyle(color: Colors.white, fontSize: 18.5, fontWeight: FontWeight.w900),
                              ),
                              Text(
                                '${vendor['id'] ?? 'VENDOR'} • Cafeteria ${vendor['cafeteriaId'] ?? ''}',
                                style: const TextStyle(color: Color(0xFFC7D2FE), fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Kitchen Notifications',
                          onPressed: () => _showNotificationsSheet(context, ref),
                          icon: Badge(
                            isLabelVisible: ops.unreadNotificationCount > 0,
                            label: Text('${ops.unreadNotificationCount}'),
                            child: const Icon(Icons.notifications_outlined, color: Colors.white),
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
                            color: VendorTheme.teal.withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: const Color(0xFF2DD4BF)),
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
                    // Featured Revenue & Volume Banner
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
                                  "TODAY'S SALES",
                                  style: TextStyle(color: Color(0xFFC7D2FE), fontSize: 10.5, fontWeight: FontWeight.w800, letterSpacing: 0.6),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '₹${todaySales.toStringAsFixed(0)}',
                                  style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900),
                                ),
                              ],
                            ),
                          ),
                          _HeroMiniStat(
                            label: 'Today Orders',
                            value: '${todayOrders.length}',
                            onTap: () {
                              ref.read(vendorOrderFilterProvider.notifier).state = 'ACTIVE';
                              onNavigateToTab(1);
                            },
                          ),
                          const SizedBox(width: 10),
                          _HeroMiniStat(
                            label: 'In Queue',
                            value: '${activeOrders.length}',
                            highlight: activeOrders.isNotEmpty,
                            onTap: () {
                              ref.read(vendorOrderFilterProvider.notifier).state = 'ACTIVE';
                              onNavigateToTab(1);
                            },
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
                  if (ops.liveBanner != null) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: VendorTheme.indigoLight,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: VendorTheme.indigo.withValues(alpha: 0.35)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.notifications_active_rounded, color: VendorTheme.indigo, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              ops.liveBanner!,
                              style: const TextStyle(color: VendorTheme.navy, fontWeight: FontWeight.w700, fontSize: 13),
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            onPressed: () => ref.read(vendorOpsProvider.notifier).clearLiveBanner(),
                            icon: const Icon(Icons.close, size: 18, color: VendorTheme.muted),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],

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
                    const SizedBox(height: 16),
                  ],

                  // Live Kitchen Pipeline
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Live Kitchen Pipeline',
                          style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: VendorTheme.navy)),
                      TextButton(
                        onPressed: () {
                          ref.read(vendorOrderFilterProvider.notifier).state = 'HISTORY';
                          onNavigateToTab(1);
                        },
                        child: Text(
                          'Done ${countStatus('COMPLETED')} • Rejected ${countStatus('REJECTED')}',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: pipelineStages.map((stage) {
                      final (label, count, color, icon, filterKey) = stage;
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () {
                              ref.read(vendorOrderFilterProvider.notifier).state = filterKey;
                              onNavigateToTab(1);
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: count > 0 ? color.withValues(alpha: 0.45) : VendorTheme.border,
                                  width: count > 0 ? 1.5 : 1,
                                ),
                              ),
                              child: Column(
                                children: [
                                  CircleAvatar(
                                    radius: 15,
                                    backgroundColor: color.withValues(alpha: 0.12),
                                    child: Icon(icon, color: color, size: 16),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    '$count',
                                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: color),
                                  ),
                                  Text(
                                    label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 11, color: VendorTheme.muted, fontWeight: FontWeight.w700),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 18),
                  // Quick Kitchen Operations
                  const Text('Quick Kitchen Actions',
                      style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: VendorTheme.navy)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _QuickActionTile(
                        icon: Icons.notifications_active_outlined,
                        title: 'New Orders',
                        subtitle: '${countStatus('NEW')} waiting',
                        color: VendorTheme.accent,
                        onTap: () {
                          ref.read(vendorOrderFilterProvider.notifier).state = 'NEW';
                          onNavigateToTab(1);
                        },
                      ),
                      const SizedBox(width: 10),
                      _QuickActionTile(
                        icon: Icons.restaurant_menu_rounded,
                        title: 'Menu & Dishes',
                        subtitle: '${ops.foodItems.length} items',
                        color: VendorTheme.indigo,
                        onTap: () => onNavigateToTab(2),
                      ),
                      const SizedBox(width: 10),
                      _QuickActionTile(
                        icon: Icons.inventory_2_outlined,
                        title: 'Live Stock',
                        subtitle: lowStockCount > 0 ? '$lowStockCount alert' : 'Healthy',
                        color: lowStockCount > 0 ? VendorTheme.danger : VendorTheme.teal,
                        onTap: () => onNavigateToTab(2),
                      ),
                    ],
                  ),

                  const SizedBox(height: 18),
                  // Visual Order Breakdown Chart
                  _KitchenOrderChartCard(
                    newCount: countStatus('NEW'),
                    prepCount: countStatus('ACCEPTED') + countStatus('PREPARING'),
                    readyCount: countStatus('READY FOR PICKUP'),
                    completedCount: countStatus('COMPLETED'),
                    rejectedCount: countStatus('REJECTED') + countStatus('CANCELLED'),
                  ),

                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Incoming & Active Queue',
                          style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: VendorTheme.navy)),
                      TextButton(onPressed: () => onNavigateToTab(1), child: const Text('Full Queue →')),
                    ],
                  ),
                  if (activeOrders.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: const BoxDecoration(
                                color: VendorTheme.tealLight,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.check_circle_outline_rounded, size: 36, color: VendorTheme.teal),
                            ),
                            const SizedBox(height: 10),
                            const Text('All caught up!', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
                            const SizedBox(height: 4),
                            const Text(
                              'New paid employee orders will appear here in real time.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: VendorTheme.muted, fontSize: 12.5),
                            ),
                            const SizedBox(height: 14),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: () => onNavigateToTab(2),
                                  icon: const Icon(Icons.fastfood_outlined, size: 17),
                                  label: const Text('Manage Menu'),
                                ),
                                const SizedBox(width: 10),
                                ElevatedButton.icon(
                                  onPressed: () {
                                    ref.read(vendorOrderFilterProvider.notifier).state = 'HISTORY';
                                    onNavigateToTab(1);
                                  },
                                  icon: const Icon(Icons.history_rounded, size: 17),
                                  label: const Text('Order History'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    ...activeOrders.take(5).map((o) => _VendorOrderCard(order: o)),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroMiniStat extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;
  final VoidCallback onTap;

  const _HeroMiniStat({
    required this.label,
    required this.value,
    this.highlight = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: highlight ? VendorTheme.accent.withValues(alpha: 0.25) : Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: highlight ? const Color(0xFFFDBA74) : Colors.white.withValues(alpha: 0.14),
          ),
        ),
        child: Column(
          children: [
            Text(value, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
            Text(label, style: const TextStyle(color: Color(0xFFC7D2FE), fontSize: 10.5, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

class _KitchenOrderChartCard extends StatelessWidget {
  final int newCount;
  final int prepCount;
  final int readyCount;
  final int completedCount;
  final int rejectedCount;

  const _KitchenOrderChartCard({
    required this.newCount,
    required this.prepCount,
    required this.readyCount,
    required this.completedCount,
    required this.rejectedCount,
  });

  @override
  Widget build(BuildContext context) {
    final total = newCount + prepCount + readyCount + completedCount + rejectedCount;
    final segments = [
      ('New', newCount, VendorTheme.accent),
      ('In Prep', prepCount, VendorTheme.indigo),
      ('Ready', readyCount, VendorTheme.warning),
      ('Completed', completedCount, VendorTheme.teal),
      ('Rejected', rejectedCount, VendorTheme.danger),
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: VendorTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Order Fulfillment Chart', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: VendorTheme.navy)),
              Text('$total total orders', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: VendorTheme.muted)),
            ],
          ),
          const SizedBox(height: 12),
          if (total == 0)
            const Text('No orders yet — chart updates live as orders arrive.',
                style: TextStyle(color: VendorTheme.muted, fontSize: 12.5))
          else ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                height: 14,
                child: Row(
                  children: segments
                      .where((s) => s.$2 > 0)
                      .map((s) => Expanded(
                            flex: s.$2,
                            child: Container(color: s.$3),
                          ))
                      .toList(),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 14,
              runSpacing: 8,
              children: segments
                  .map((s) => Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(color: s.$3, shape: BoxShape.circle),
                          ),
                          const SizedBox(width: 5),
                          Text('${s.$1}: ${s.$2}',
                              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: VendorTheme.navy)),
                        ],
                      ))
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: VendorTheme.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 18),
              ),
              const SizedBox(height: 10),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5, color: VendorTheme.navy),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color),
              ),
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

    final newCount = ops.orders.where((o) => o['status'] == 'NEW').length;
    final activeCount = ops.orders.where((o) => ['NEW', 'ACCEPTED', 'PREPARING', 'READY FOR PICKUP'].contains(o['status'])).length;
    final historyCount = ops.orders.where((o) => ['COMPLETED', 'REJECTED', 'CANCELLED'].contains(o['status'])).length;

    return Scaffold(
      body: Column(
        children: [
          Container(
            padding: EdgeInsets.fromLTRB(18, MediaQuery.of(context).padding.top + 14, 14, 16),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF0F172A), Color(0xFF1E1B4B)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Kitchen Order Queue',
                          style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Accept, prepare & verify pickup OTPs',
                          style: TextStyle(color: Color(0xFFC7D2FE), fontSize: 12),
                        ),
                      ],
                    ),
                    IconButton(
                      onPressed: () => ref.read(vendorOpsProvider.notifier).refreshAll(),
                      icon: const Icon(Icons.refresh_rounded, color: Colors.white70),
                      tooltip: 'Refresh Orders',
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _OrderFilterPill(
                      label: 'New ($newCount)',
                      selected: filter == 'NEW',
                      accentColor: VendorTheme.accent,
                      onTap: () => ref.read(vendorOrderFilterProvider.notifier).state = 'NEW',
                    ),
                    const SizedBox(width: 8),
                    _OrderFilterPill(
                      label: 'In Kitchen ($activeCount)',
                      selected: filter == 'ACTIVE',
                      accentColor: VendorTheme.indigo,
                      onTap: () => ref.read(vendorOrderFilterProvider.notifier).state = 'ACTIVE',
                    ),
                    const SizedBox(width: 8),
                    _OrderFilterPill(
                      label: 'History ($historyCount)',
                      selected: filter == 'HISTORY',
                      accentColor: VendorTheme.teal,
                      onTap: () => ref.read(vendorOrderFilterProvider.notifier).state = 'HISTORY',
                    ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search by Order ID, Employee name or ID...',
                prefixIcon: Icon(Icons.search_rounded),
              ),
              onChanged: (v) => setState(() => _search = v),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => ref.read(vendorOpsProvider.notifier).refreshAll(),
              child: filtered.isEmpty
                  ? ListView(
                      children: const [
                        SizedBox(height: 80),
                        Center(
                          child: Column(
                            children: [
                              Icon(Icons.receipt_long_outlined, size: 42, color: VendorTheme.muted),
                              SizedBox(height: 10),
                              Text(
                                'No orders match this filter.',
                                style: TextStyle(color: VendorTheme.muted, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                      ],
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                      itemCount: filtered.length,
                      itemBuilder: (_, idx) => _VendorOrderCard(order: filtered[idx]),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OrderFilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final Color accentColor;
  final VoidCallback onTap;

  const _OrderFilterPill({
    required this.label,
    required this.selected,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
          decoration: BoxDecoration(
            color: selected ? accentColor : Colors.white.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? accentColor : Colors.white.withValues(alpha: 0.15),
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white,
              fontSize: 11.5,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ),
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
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(18, 14, 12, 14),
                decoration: const BoxDecoration(
                  color: VendorTheme.navy,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.cancel_outlined, color: VendorTheme.danger, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Reject Order ${order['id']}',
                        style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close_rounded, color: Colors.white70, size: 20),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: ctrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Rejection Reason (mandatory)',
                        hintText: 'e.g., Item out of stock, kitchen closed',
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text('Cancel'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: VendorTheme.danger),
                            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
                            child: const Text('Confirm Reject'),
                          ),
                        ),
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
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(18, 14, 12, 14),
                decoration: const BoxDecoration(
                  color: VendorTheme.navy,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.verified_user_outlined, color: Color(0xFF2DD4BF), size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Handover Order ${order['id']}',
                        style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close_rounded, color: Colors.white70, size: 20),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: VendorTheme.tealLight,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Expected Pickup OTP', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: VendorTheme.navy)),
                          Text('${order['pickupOtp']}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: VendorTheme.teal, letterSpacing: 3)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: ctrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Enter Employee Pickup OTP',
                        hintText: '4-digit OTP or leave blank',
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text('Cancel'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: VendorTheme.teal),
                            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
                            child: const Text('Complete'),
                          ),
                        ),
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
