import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme.dart';
import '../providers/vendor_providers.dart';

class VendorFoodInventoryScreen extends ConsumerWidget {
  const VendorFoodInventoryScreen({super.key});

  Future<void> _showAddFoodModal(BuildContext context, WidgetRef ref, List<Map<String, dynamic>> categories) async {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final ingredientsCtrl = TextEditingController();
    final imageCtrl = TextEditingController();
    final priceCtrl = TextEditingController(text: '120');
    final stockCtrl = TextEditingController(text: '25');
    final prepCtrl = TextEditingController(text: '15');
    String catId = categories.isNotEmpty ? categories.first['id'].toString() : 'CAT-LN';
    bool isVeg = true;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Add Menu Item'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Dish Name')),
                const SizedBox(height: 8),
                TextField(controller: descCtrl, decoration: const InputDecoration(labelText: 'Description')),
                const SizedBox(height: 8),
                TextField(
                  controller: ingredientsCtrl,
                  decoration: const InputDecoration(labelText: 'Ingredients (comma-separated)'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: imageCtrl,
                  decoration: const InputDecoration(labelText: 'Food Image URL (https://...)'),
                ),
                const SizedBox(height: 8),
                TextField(controller: priceCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Price (₹)')),
                const SizedBox(height: 8),
                TextField(controller: stockCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Initial Stock')),
                const SizedBox(height: 8),
                TextField(controller: prepCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Prep Time (mins)')),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: catId,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: categories
                      .map((c) => DropdownMenuItem(value: c['id'].toString(), child: Text(c['name'].toString())))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => catId = v);
                  },
                ),
                CheckboxListTile(
                  value: isVeg,
                  onChanged: (v) => setState(() => isVeg = v ?? true),
                  title: const Text('Vegetarian'),
                  contentPadding: EdgeInsets.zero,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                final ingredients = ingredientsCtrl.text
                    .split(',')
                    .map((s) => s.trim())
                    .where((s) => s.isNotEmpty)
                    .toList();
                final err = await ref.read(vendorOpsProvider.notifier).createFoodItem({
                  'name': nameCtrl.text.trim(),
                  'description': descCtrl.text.trim(),
                  'ingredients': ingredients,
                  'imageUrl': imageCtrl.text.trim(),
                  'price': double.tryParse(priceCtrl.text) ?? 100,
                  'stock': int.tryParse(stockCtrl.text) ?? 20,
                  'prepTimeMinutes': int.tryParse(prepCtrl.text) ?? 15,
                  'categoryId': catId,
                  'isVeg': isVeg,
                });
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  if (err != null) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
                  }
                }
              },
              child: const Text('Add Dish'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ops = ref.watch(vendorOpsProvider);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Food & Inventory'),
          actions: [
            IconButton(
              icon: const Icon(Icons.add_circle_outline),
              onPressed: () => _showAddFoodModal(context, ref, ops.categories),
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Menu Items'),
              Tab(text: 'Inventory Stock'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: ops.foodItems.length,
              itemBuilder: (_, idx) {
                final item = ops.foodItems[idx];
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    title: Text(item['name'].toString(), style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text('₹${item['price']} • Stock: ${item['stock']} • ${item['isVeg'] == true ? 'Veg' : 'Non-Veg'}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Switch(
                          value: item['isAvailable'] == true,
                          onChanged: (v) => ref.read(vendorOpsProvider.notifier).toggleAvailability(item['id'].toString(), v),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, color: VendorTheme.danger),
                          onPressed: () => ref.read(vendorOpsProvider.notifier).removeFoodItem(item['id'].toString()),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: ops.inventory.length,
              itemBuilder: (_, idx) {
                final inv = ops.inventory[idx];
                final int stock = (inv['stock'] as num?)?.toInt() ?? 0;
                final bool low = inv['isLowStock'] == true || stock == 0;
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(inv['foodName'].toString(),
                                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: low ? const Color(0xFFFEF2F2) : const Color(0xFFF0FDFA),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                stock == 0 ? 'OUT OF STOCK' : (low ? 'LOW STOCK: $stock' : 'IN STOCK: $stock'),
                                style: TextStyle(
                                  color: low ? VendorTheme.danger : VendorTheme.teal,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            OutlinedButton(
                              onPressed: () async {
                                final err = await ref
                                    .read(vendorOpsProvider.notifier)
                                    .adjustInventory(inv['foodItemId'].toString(), -1, 'Kitchen reduction');
                                if (context.mounted && err != null) {
                                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
                                }
                              },
                              child: const Text('-1'),
                            ),
                            const SizedBox(width: 8),
                            OutlinedButton(
                              onPressed: () => ref
                                  .read(vendorOpsProvider.notifier)
                                  .adjustInventory(inv['foodItemId'].toString(), 5, 'Restocked +5'),
                              child: const Text('+5'),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton(
                              onPressed: () => ref
                                  .read(vendorOpsProvider.notifier)
                                  .adjustInventory(inv['foodItemId'].toString(), 15, 'Restocked +15'),
                              child: const Text('+15 Restock'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
