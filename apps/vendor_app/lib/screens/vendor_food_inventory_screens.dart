import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme.dart';
import '../providers/vendor_providers.dart';

class VendorFoodInventoryScreen extends ConsumerWidget {
  const VendorFoodInventoryScreen({super.key});

  Future<void> _showFoodModal(
    BuildContext context,
    WidgetRef ref,
    List<Map<String, dynamic>> categories, {
    Map<String, dynamic>? existing,
  }) async {
    final isEdit = existing != null;
    final nameCtrl = TextEditingController(text: existing?['name']?.toString() ?? '');
    final descCtrl = TextEditingController(text: existing?['description']?.toString() ?? '');
    final ingredientsCtrl = TextEditingController(
      text: existing != null ? List<String>.from(existing['ingredients'] ?? []).join(', ') : '',
    );
    final imageCtrl = TextEditingController(text: existing?['imageUrl']?.toString() ?? '');
    final priceCtrl = TextEditingController(text: existing?['price']?.toString() ?? '120');
    final stockCtrl = TextEditingController(text: existing?['stock']?.toString() ?? '25');
    final prepCtrl = TextEditingController(text: existing?['prepTimeMinutes']?.toString() ?? '15');
    String catId = existing?['categoryId']?.toString() ??
        (categories.isNotEmpty ? categories.first['id'].toString() : 'CAT-LN');
    bool isVeg = existing?['isVeg'] ?? true;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(isEdit ? 'Edit Menu Item' : 'Add Menu Item'),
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
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                          controller: priceCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Price (₹)')),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                          controller: stockCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Stock')),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                    controller: prepCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Prep Time (mins)')),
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
                final payload = {
                  'name': nameCtrl.text.trim(),
                  'description': descCtrl.text.trim(),
                  'ingredients': ingredients,
                  'imageUrl': imageCtrl.text.trim(),
                  'price': double.tryParse(priceCtrl.text) ?? 100,
                  'stock': int.tryParse(stockCtrl.text) ?? 20,
                  'prepTimeMinutes': int.tryParse(prepCtrl.text) ?? 15,
                  'categoryId': catId,
                  'isVeg': isVeg,
                };
                final err = isEdit
                    ? await ref.read(vendorOpsProvider.notifier).updateFoodItem(existing['id'].toString(), payload)
                    : await ref.read(vendorOpsProvider.notifier).createFoodItem(payload);
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  if (err != null) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
                  }
                }
              },
              child: Text(isEdit ? 'Save Changes' : 'Add Dish'),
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
          title: const Text('Menu & Inventory'),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                onPressed: () => _showFoodModal(context, ref, ops.categories),
                icon: const Icon(Icons.add, size: 17),
                label: const Text('Add Dish', style: TextStyle(fontSize: 12.5)),
              ),
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Menu Catalog'),
              Tab(text: 'Live Inventory'),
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
                final img = item['imageUrl']?.toString() ?? '';
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            width: 72,
                            height: 72,
                            color: VendorTheme.indigoLight,
                            child: img.isNotEmpty
                                ? Image.network(
                                    img,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => const Icon(Icons.fastfood, color: VendorTheme.indigo),
                                  )
                                : const Icon(Icons.fastfood, color: VendorTheme.indigo),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(item['name'].toString(), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
                              const SizedBox(height: 3),
                              Text('₹${item['price']} • ${item['prepTimeMinutes']}m • Stock: ${item['stock']}',
                                  style: const TextStyle(fontSize: 12, color: VendorTheme.muted, fontWeight: FontWeight.w600)),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: item['isVeg'] == true ? VendorTheme.tealLight : const Color(0xFFFEF2F2),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      item['isVeg'] == true ? 'VEG' : 'NON-VEG',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        color: item['isVeg'] == true ? VendorTheme.teal : VendorTheme.danger,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  InkWell(
                                    onTap: () => _showFoodModal(context, ref, ops.categories, existing: item),
                                    child: const Text('Edit', style: TextStyle(fontSize: 12, color: VendorTheme.indigo, fontWeight: FontWeight.w700)),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Column(
                          children: [
                            Switch(
                              value: item['isAvailable'] == true,
                              onChanged: (v) => ref.read(vendorOpsProvider.notifier).toggleAvailability(item['id'].toString(), v),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(Icons.delete_outline, color: VendorTheme.danger, size: 19),
                              onPressed: () => ref.read(vendorOpsProvider.notifier).removeFoodItem(item['id'].toString()),
                            ),
                          ],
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
                final double ratio = (stock / 50).clamp(0.0, 1.0);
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
                            Expanded(
                              child: Text(inv['foodName'].toString(),
                                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: low ? const Color(0xFFFEF2F2) : VendorTheme.tealLight,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                stock == 0 ? 'OUT OF STOCK' : (low ? 'LOW STOCK: $stock' : 'IN STOCK: $stock'),
                                style: TextStyle(
                                  color: low ? VendorTheme.danger : VendorTheme.teal,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: ratio,
                            minHeight: 7,
                            backgroundColor: VendorTheme.bg,
                            color: stock == 0 ? VendorTheme.danger : (low ? VendorTheme.warning : VendorTheme.teal),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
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
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => ref
                                    .read(vendorOpsProvider.notifier)
                                    .adjustInventory(inv['foodItemId'].toString(), 5, 'Restocked +5'),
                                child: const Text('+5'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 2,
                              child: ElevatedButton(
                                onPressed: () => ref
                                    .read(vendorOpsProvider.notifier)
                                    .adjustInventory(inv['foodItemId'].toString(), 15, 'Restocked +15'),
                                child: const Text('+15 Restock'),
                              ),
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
