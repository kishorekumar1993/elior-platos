import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/theme.dart';
import '../providers/app_providers.dart';
import '../widgets/common_widgets.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  IconData _catIcon(String name) {
    switch (name.toLowerCase()) {
      case 'breakfast':
        return Icons.wb_sunny_outlined;
      case 'lunch':
        return Icons.rice_bowl_outlined;
      case 'snacks':
        return Icons.tapas_outlined;
      case 'beverages':
        return Icons.local_cafe_outlined;
      default:
        return Icons.restaurant_outlined;
    }
  }

  void _showNotificationsSheet(BuildContext context, WidgetRef ref) {
    final notifs = ref.read(notificationsProvider).items;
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
              const Text('Notifications & Alerts', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              TextButton(
                onPressed: () {
                  ref.read(notificationsProvider.notifier).fetchNotifications();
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
                child: Text('No notifications yet. Order updates will appear here.',
                    style: TextStyle(color: PlatosTheme.muted)),
              ),
            )
          else
            ...notifs.take(15).map((n) {
              final unread = n['isRead'] != true;
              return ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                leading: CircleAvatar(
                  radius: 18,
                  backgroundColor: unread ? PlatosTheme.accentLight : PlatosTheme.bg,
                  child: Icon(
                    Icons.notifications_active_rounded,
                    size: 18,
                    color: unread ? PlatosTheme.accent : PlatosTheme.muted,
                  ),
                ),
                title: Text(
                  n['title']?.toString() ?? 'Order Update',
                  style: TextStyle(fontWeight: unread ? FontWeight.w800 : FontWeight.w600, fontSize: 13.5),
                ),
                subtitle: Text(
                  n['body']?.toString() ?? '',
                  style: const TextStyle(fontSize: 12, color: PlatosTheme.muted),
                ),
                trailing: unread
                    ? Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(color: PlatosTheme.accent, shape: BoxShape.circle),
                      )
                    : null,
                onTap: () {
                  if (n['id'] != null) {
                    ref.read(notificationsProvider.notifier).markRead(n['id'].toString());
                  }
                  Navigator.pop(ctx);
                  if (n['referenceId'] != null) {
                    context.push('/orders/${n['referenceId']}');
                  }
                },
              );
            }),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final catalog = ref.watch(catalogProvider);
    final orders = ref.watch(ordersProvider);
    final notifs = ref.watch(notificationsProvider);
    final cart = ref.watch(cartProvider);
    final user = auth.user ?? {};

    final featured = catalog.foodItems.where((i) => i['isFeatured'] == true).toList();
    final popular = catalog.foodItems.where((i) => i['isPopular'] == true).toList();
    final activeOrder = orders.activeOrders.isNotEmpty ? orders.activeOrders.first : null;
    final recentOrder = orders.pastOrders.isNotEmpty ? orders.pastOrders.first : null;

    return Scaffold(
      bottomNavigationBar: cart.totalCount > 0 ? _FloatingCartBar(cart: cart) : null,
      body: RefreshIndicator(
        onRefresh: () async {
          await ref.read(catalogProvider.notifier).refreshFoodItems();
          await ref.read(ordersProvider.notifier).fetchOrders();
          await ref.read(notificationsProvider.notifier).fetchNotifications();
        },
        child: CustomScrollView(
          slivers: [
            // Gradient App Header with Cafeteria Selector, Notification Bell & Quick Search
            SliverToBoxAdapter(
              child: Container(
                padding: EdgeInsets.fromLTRB(18, MediaQuery.of(context).padding.top + 14, 18, 20),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [PlatosTheme.navy, PlatosTheme.navySoft],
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
                        CircleAvatar(
                          radius: 22,
                          backgroundColor: PlatosTheme.accent,
                          child: Text(
                            (user['name']?.toString().isNotEmpty == true) ? user['name'].toString()[0] : 'E',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Hello, ${user['name'] ?? 'Employee'}',
                                style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800),
                              ),
                              Text(
                                '${user['employeeId'] ?? ''} • ${user['department'] ?? ''}',
                                style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Notifications',
                          onPressed: () => _showNotificationsSheet(context, ref),
                          icon: Badge(
                            isLabelVisible: notifs.unreadCount > 0,
                            label: Text('${notifs.unreadCount}'),
                            child: const Icon(Icons.notifications_outlined, color: Colors.white),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Refresh',
                          onPressed: () {
                            ref.read(catalogProvider.notifier).refreshFoodItems();
                            ref.read(ordersProvider.notifier).fetchOrders();
                            ref.read(notificationsProvider.notifier).fetchNotifications();
                          },
                          icon: const Icon(Icons.refresh_rounded, color: Colors.white70),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.09),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: catalog.selectedCafeteriaId,
                          isExpanded: true,
                          dropdownColor: PlatosTheme.navy,
                          icon: const Icon(Icons.keyboard_arrow_down, color: PlatosTheme.accent),
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13.5),
                          items: catalog.cafeterias
                              .map((c) => DropdownMenuItem<String>(
                                    value: c['id'] as String,
                                    child: Row(
                                      children: [
                                        const Icon(Icons.location_on, color: PlatosTheme.accent, size: 16),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text('${c['name']} (${c['operatingHours']})', overflow: TextOverflow.ellipsis),
                                        ),
                                      ],
                                    ),
                                  ))
                              .toList(),
                          onChanged: (val) {
                            if (val != null) ref.read(catalogProvider.notifier).selectCafeteria(val);
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => context.go('/menu'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.search_rounded, color: PlatosTheme.muted, size: 20),
                            SizedBox(width: 10),
                            Text(
                              'Search dishes, combos, beverages...',
                              style: TextStyle(color: PlatosTheme.muted, fontSize: 13.5, fontWeight: FontWeight.w500),
                            ),
                          ],
                        ),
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
                  // Live Push Notification Banner
                  if (notifs.liveBanner != null) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: PlatosTheme.tealLight,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: PlatosTheme.teal.withValues(alpha: 0.4)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.notifications_active_rounded, color: PlatosTheme.teal, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              notifs.liveBanner!,
                              style: const TextStyle(color: PlatosTheme.navy, fontWeight: FontWeight.w700, fontSize: 13),
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            onPressed: () => ref.read(notificationsProvider.notifier).clearBanner(),
                            icon: const Icon(Icons.close, size: 18, color: PlatosTheme.muted),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],

                  // Live Active Order Tracker
                  if (activeOrder != null) ...[
                    _ActiveOrderBanner(order: activeOrder),
                    const SizedBox(height: 18),
                  ],

                  // Category Quick Tiles
                  const Text('What are you craving?', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: PlatosTheme.navy)),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 92,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: catalog.categories.map((cat) {
                        final name = cat['name'].toString();
                        return GestureDetector(
                          onTap: () {
                            ref.read(catalogProvider.notifier).selectCategory(cat['id'] as String);
                            context.go('/menu');
                          },
                          child: Container(
                            width: 86,
                            margin: const EdgeInsets.only(right: 12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: PlatosTheme.border),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                CircleAvatar(
                                  radius: 22,
                                  backgroundColor: PlatosTheme.accentLight,
                                  child: Icon(_catIcon(name), color: PlatosTheme.accent, size: 22),
                                ),
                                const SizedBox(height: 6),
                                Text(name, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Featured Dishes Carousel
                  if (featured.isNotEmpty) ...[
                    const Text("Chef's Featured Today", style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: PlatosTheme.navy)),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 224,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: featured.length,
                        itemBuilder: (_, idx) {
                          final item = featured[idx];
                          return _FeaturedFoodCard(item: item);
                        },
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],

                  // Popular Menu
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("Today's Popular Picks", style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: PlatosTheme.navy)),
                      TextButton(onPressed: () => context.go('/menu'), child: const Text('Explore All →')),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ...popular.take(5).map((item) => _FoodListCard(item: item)),

                  if (recentOrder != null) ...[
                    const SizedBox(height: 18),
                    const Text('Quick Reorder', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: PlatosTheme.navy)),
                    const SizedBox(height: 8),
                    Card(
                      child: ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: PlatosTheme.tealLight,
                          child: Icon(Icons.history, color: PlatosTheme.teal),
                        ),
                        title: Text('${recentOrder['id']} • ₹${recentOrder['totalAmount']}',
                            style: const TextStyle(fontWeight: FontWeight.w800)),
                        subtitle: Text('${recentOrder['vendorName']} • ${recentOrder['status']}'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => context.push('/orders/${recentOrder['id']}'),
                      ),
                    ),
                  ],
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActiveOrderBanner extends StatelessWidget {
  final Map<String, dynamic> order;
  const _ActiveOrderBanner({required this.order});

  @override
  Widget build(BuildContext context) {
    final status = order['status'].toString();
    final step = switch (status) {
      'NEW' => 1,
      'ACCEPTED' => 2,
      'PREPARING' => 3,
      'READY FOR PICKUP' => 4,
      _ => 1,
    };

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () => context.push('/orders/${order['id']}'),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFFFFF7ED), Color(0xFFFFEDD5)]),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: PlatosTheme.accent.withValues(alpha: 0.45)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.takeout_dining, color: PlatosTheme.accent, size: 20),
                    const SizedBox(width: 8),
                    Text('Order ${order['id']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: PlatosTheme.navy, borderRadius: BorderRadius.circular(8)),
                  child: Text('OTP ${order['pickupOtp']}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12)),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text('${order['vendorName']} • Slot ${order['pickupSlot']} • $status',
                style: const TextStyle(fontSize: 12.5, color: PlatosTheme.navy, fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            Row(
              children: List.generate(4, (i) {
                final active = (i + 1) <= step;
                return Expanded(
                  child: Container(
                    height: 5,
                    margin: EdgeInsets.only(right: i < 3 ? 6 : 0),
                    decoration: BoxDecoration(
                      color: active ? PlatosTheme.accent : Colors.black12,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeaturedFoodCard extends ConsumerWidget {
  final Map<String, dynamic> item;
  const _FeaturedFoodCard({required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final available = item['isAvailable'] == true && ((item['stock'] as num?) ?? 0) > 0;
    return GestureDetector(
      onTap: () => context.push('/food/${item['id']}'),
      child: Container(
        width: 196,
        margin: const EdgeInsets.only(right: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: PlatosTheme.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                SizedBox(
                  height: 118,
                  width: double.infinity,
                  child: FoodImageBox(imageUrl: item['imageUrl'], size: 118, radius: 0),
                ),
                Positioned(
                  top: 8,
                  left: 8,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(6)),
                    child: VegIndicator(isVeg: item['isVeg'] == true),
                  ),
                ),
                Positioned(
                  bottom: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.7), borderRadius: BorderRadius.circular(12)),
                    child: Text('${item['prepTimeMinutes']} min', style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(11),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item['name'].toString(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: PlatosTheme.navy),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${item['calories'] ?? 350} kcal',
                    style: const TextStyle(fontSize: 11, color: PlatosTheme.muted),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('₹${item['price']}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: PlatosTheme.navy)),
                      if (available) _CartStepperButton(item: item, compact: true),
                    ],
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

class MenuScreen extends ConsumerWidget {
  const MenuScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(catalogProvider);
    final cart = ref.watch(cartProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Cafeteria Menu')),
      bottomNavigationBar: cart.totalCount > 0 ? _FloatingCartBar(cart: cart) : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search dishes, bowls, coffee...',
                prefixIcon: Icon(Icons.search_rounded),
              ),
              onChanged: (v) => ref.read(catalogProvider.notifier).setSearch(v),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: const Text('All'),
                    selected: catalog.selectedCategoryId == null,
                    onSelected: (_) => ref.read(catalogProvider.notifier).selectCategory(null),
                  ),
                ),
                ...catalog.categories.map((cat) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(cat['name'].toString()),
                        selected: catalog.selectedCategoryId == cat['id'],
                        onSelected: (_) => ref.read(catalogProvider.notifier).selectCategory(cat['id'] as String),
                      ),
                    )),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: catalog.loading
                ? const Center(child: CircularProgressIndicator())
                : catalog.foodItems.isEmpty
                    ? const Center(child: Text('No menu items found for this cafeteria/category.'))
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: catalog.foodItems.length,
                        itemBuilder: (_, idx) => _FoodListCard(item: catalog.foodItems[idx]),
                      ),
          ),
        ],
      ),
    );
  }
}

class _FoodListCard extends ConsumerWidget {
  final Map<String, dynamic> item;
  const _FoodListCard({required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool available = item['isAvailable'] == true && ((item['stock'] as num?) ?? 0) > 0;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.push('/food/${item['id']}'),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              FoodImageBox(imageUrl: item['imageUrl'], size: 88, radius: 14),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        VegIndicator(isVeg: item['isVeg'] == true),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            item['name'].toString(),
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5, color: PlatosTheme.navy),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item['description']?.toString() ?? '',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: PlatosTheme.muted, height: 1.3),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('₹${item['price']}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15.5, color: PlatosTheme.navy)),
                            Text('${item['prepTimeMinutes']} min • ${item['calories'] ?? 350} kcal',
                                style: const TextStyle(fontSize: 11, color: PlatosTheme.muted)),
                          ],
                        ),
                        available
                            ? _CartStepperButton(item: item)
                            : Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(color: const Color(0xFFFEF2F2), borderRadius: BorderRadius.circular(8)),
                                child: const Text('Out of Stock', style: TextStyle(color: PlatosTheme.danger, fontSize: 11.5, fontWeight: FontWeight.w700)),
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
  }
}

class _CartStepperButton extends ConsumerWidget {
  final Map<String, dynamic> item;
  final bool compact;

  const _CartStepperButton({required this.item, this.compact = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartProvider);
    final foodId = item['id'].toString();
    final cartItem = cart.findCartItemByFoodId(foodId);
    final qty = (cartItem?['quantity'] as num?)?.toInt() ?? 0;

    if (qty <= 0) {
      return InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () async {
          final err = await ref.read(cartProvider.notifier).addItem(foodItemId: foodId, quantity: 1);
          if (context.mounted && err != null) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
          }
        },
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: compact ? 11 : 14, vertical: compact ? 6 : 7),
          decoration: BoxDecoration(
            color: PlatosTheme.accent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            '+ Add',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: compact ? 11.5 : 12.5),
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: PlatosTheme.accentLight,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: PlatosTheme.accent, width: 1.2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            borderRadius: const BorderRadius.horizontal(left: Radius.circular(9)),
            onTap: () async {
              final itemId = cartItem!['itemId'].toString();
              final err = await ref.read(cartProvider.notifier).updateQuantity(itemId, qty - 1);
              if (context.mounted && err != null) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
              }
            },
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: compact ? 7 : 9, vertical: compact ? 4 : 5),
              child: Icon(Icons.remove_rounded, size: compact ? 15 : 17, color: PlatosTheme.accent),
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: compact ? 4 : 6),
            child: Text(
              '$qty',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: compact ? 12.5 : 13.5, color: PlatosTheme.navy),
            ),
          ),
          InkWell(
            borderRadius: const BorderRadius.horizontal(right: Radius.circular(9)),
            onTap: () async {
              final itemId = cartItem!['itemId'].toString();
              final err = await ref.read(cartProvider.notifier).updateQuantity(itemId, qty + 1);
              if (context.mounted && err != null) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
              }
            },
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: compact ? 7 : 9, vertical: compact ? 4 : 5),
              child: Icon(Icons.add_rounded, size: compact ? 15 : 17, color: PlatosTheme.accent),
            ),
          ),
        ],
      ),
    );
  }
}

class _FloatingCartBar extends StatelessWidget {
  final CartState cart;
  const _FloatingCartBar({required this.cart});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: PlatosTheme.navy,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: PlatosTheme.navy.withValues(alpha: 0.25),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: InkWell(
        onTap: () => context.go('/cart'),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: PlatosTheme.accent,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '${cart.totalCount} item${cart.totalCount > 1 ? 's' : ''}',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                '₹${cart.totalAmount.toStringAsFixed(0)} (incl. tax)',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14.5),
              ),
            ),
            const Text(
              'View Cart',
              style: TextStyle(color: Color(0xFFFDBA74), fontWeight: FontWeight.w800, fontSize: 13.5),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.arrow_forward_rounded, color: Color(0xFFFDBA74), size: 17),
          ],
        ),
      ),
    );
  }
}
