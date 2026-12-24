import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/theme.dart';
import '../providers/app_providers.dart';
import '../widgets/common_widgets.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final catalog = ref.watch(catalogProvider);
    final orders = ref.watch(ordersProvider);
    final user = auth.user ?? {};

    final featured = catalog.foodItems.where((i) => i['isFeatured'] == true).toList();
    final popular = catalog.foodItems.where((i) => i['isPopular'] == true).toList();
    final activeOrder = orders.activeOrders.isNotEmpty ? orders.activeOrders.first : null;
    final recentOrder = orders.pastOrders.isNotEmpty ? orders.pastOrders.first : null;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Hi, ${user['name'] ?? 'Employee'}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            Text(
              '${user['employeeId'] ?? ''} • ${user['officeLocation'] ?? ''}',
              style: const TextStyle(fontSize: 11.5, color: PlatosTheme.muted, fontWeight: FontWeight.w500),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () {
              ref.read(catalogProvider.notifier).refreshFoodItems();
              ref.read(ordersProvider.notifier).fetchOrders();
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await ref.read(catalogProvider.notifier).refreshFoodItems();
          await ref.read(ordersProvider.notifier).fetchOrders();
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Cafeteria Selector Card
            Card(
              color: PlatosTheme.navy,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'ACTIVE OFFICE CAFETERIA',
                      style: TextStyle(color: PlatosTheme.accent, fontSize: 11, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: catalog.selectedCafeteriaId,
                      dropdownColor: PlatosTheme.navy,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: const Color(0xFF17233A),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                      ),
                      items: catalog.cafeterias
                          .map((c) => DropdownMenuItem<String>(
                                value: c['id'] as String,
                                child: Text('${c['name']} (${c['operatingHours']})'),
                              ))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) ref.read(catalogProvider.notifier).selectCafeteria(val);
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Active Order Banner
            if (activeOrder != null) ...[
              InkWell(
                onTap: () => context.push('/orders/${activeOrder['id']}'),
                child: Card(
                  color: const Color(0xFFFFF7ED),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: const BorderSide(color: PlatosTheme.accent),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        const CircleAvatar(
                          backgroundColor: PlatosTheme.accent,
                          child: Icon(Icons.takeout_dining, color: Colors.white),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Active Order ${activeOrder['id']} • OTP ${activeOrder['pickupOtp']}',
                                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${activeOrder['vendorName']} • Slot ${activeOrder['pickupSlot']}',
                                style: const TextStyle(fontSize: 12, color: PlatosTheme.muted),
                              ),
                            ],
                          ),
                        ),
                        OrderStatusBadge(status: activeOrder['status'].toString()),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
            ],

            // Categories
            const Text('Categories', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            SizedBox(
              height: 44,
              child: ListView(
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
                  ...catalog.categories.map((cat) {
                    final selected = catalog.selectedCategoryId == cat['id'];
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(cat['name'].toString()),
                        selected: selected,
                        onSelected: (_) {
                          ref.read(catalogProvider.notifier).selectCategory(cat['id'] as String);
                          context.go('/menu');
                        },
                      ),
                    );
                  }),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Featured Items
            if (featured.isNotEmpty) ...[
              const Text('Featured Today', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              SizedBox(
                height: 205,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: featured.length,
                  itemBuilder: (_, idx) {
                    final item = featured[idx];
                    return GestureDetector(
                      onTap: () => context.push('/food/${item['id']}'),
                      child: Container(
                        width: 175,
                        margin: const EdgeInsets.only(right: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: PlatosTheme.border),
                        ),
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Center(child: FoodImageBox(imageUrl: item['imageUrl'], size: 96, radius: 10)),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                VegIndicator(isVeg: item['isVeg'] == true),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    item['name'].toString(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                                  ),
                                ),
                              ],
                            ),
                            const Spacer(),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('₹${item['price']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                                Text('${item['prepTimeMinutes']}m', style: const TextStyle(fontSize: 11.5, color: PlatosTheme.muted)),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 18),
            ],

            // Popular / Today's Menu
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("Today's Popular Menu", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                TextButton(onPressed: () => context.go('/menu'), child: const Text('See Full Menu')),
              ],
            ),
            ...popular.take(4).map((item) => _FoodListCard(item: item)),

            if (recentOrder != null) ...[
              const SizedBox(height: 18),
              const Text('Last Completed Order', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Card(
                child: ListTile(
                  title: Text('${recentOrder['id']} • ₹${recentOrder['totalAmount']}',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text('${recentOrder['vendorName']} • ${recentOrder['status']}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/orders/${recentOrder['id']}'),
                ),
              ),
            ],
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

    return Scaffold(
      appBar: AppBar(title: const Text('Cafeteria Menu')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search dishes...',
                prefixIcon: Icon(Icons.search),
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
        borderRadius: BorderRadius.circular(14),
        onTap: () => context.push('/food/${item['id']}'),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              FoodImageBox(imageUrl: item['imageUrl'], size: 78),
              const SizedBox(width: 12),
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
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item['description']?.toString() ?? '',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: PlatosTheme.muted),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('₹${item['price']} • ${item['prepTimeMinutes']} min',
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                        available
                            ? SizedBox(
                                height: 32,
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 12)),
                                  onPressed: () async {
                                    final err = await ref
                                        .read(cartProvider.notifier)
                                        .addItem(foodItemId: item['id'] as String, quantity: 1);
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(content: Text(err ?? '${item['name']} added to cart')),
                                      );
                                    }
                                  },
                                  child: const Text('Add', style: TextStyle(fontSize: 12)),
                                ),
                              )
                            : const Text(
                                'Out of Stock',
                                style: TextStyle(color: PlatosTheme.danger, fontSize: 12, fontWeight: FontWeight.w700),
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
