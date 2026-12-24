import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme.dart';
import '../providers/vendor_providers.dart';

class VendorFoodInventoryScreen extends ConsumerStatefulWidget {
  const VendorFoodInventoryScreen({super.key});

  @override
  ConsumerState<VendorFoodInventoryScreen> createState() => _VendorFoodInventoryScreenState();
}

class _VendorFoodInventoryScreenState extends ConsumerState<VendorFoodInventoryScreen> {
  String _foodSearch = '';
  String? _selectedCategoryId;
  String _invFilter = 'ALL'; // ALL | LOW | OUT

  Future<void> _showFoodModal(
    BuildContext context,
    List<Map<String, dynamic>> categories, {
    Map<String, dynamic>? existing,
  }) async {
    final isEdit = existing != null;
    final nameCtrl = TextEditingController(text: existing?['name']?.toString() ?? '');
    final descCtrl = TextEditingController(text: existing?['description']?.toString() ?? '');
    final ingredientsCtrl = TextEditingController(
      text: existing != null ? List<String>.from(existing['ingredients'] ?? []).join(', ') : '',
    );
    final imageCtrl = TextEditingController(
      text: existing?['imageUrl']?.toString() ?? 'https://images.unsplash.com/photo-1546069901-ba9599a7e63c?w=600',
    );
    final priceCtrl = TextEditingController(text: existing?['price']?.toString() ?? '120');
    final stockCtrl = TextEditingController(text: existing?['stock']?.toString() ?? '25');
    final thresholdCtrl = TextEditingController(text: existing?['lowStockThreshold']?.toString() ?? '5');
    final prepCtrl = TextEditingController(text: existing?['prepTimeMinutes']?.toString() ?? '15');
    String catId = existing?['categoryId']?.toString() ??
        (categories.isNotEmpty ? categories.first['id'].toString() : 'CAT-LN');
    bool isVeg = existing?['isVeg'] ?? true;
    bool isFeatured = existing?['isFeatured'] ?? false;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(isEdit ? 'Edit Menu Dish' : 'Add New Dish'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (imageCtrl.text.trim().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(
                        imageCtrl.text.trim(),
                        height: 110,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          height: 110,
                          color: VendorTheme.indigoLight,
                          child: const Icon(Icons.broken_image, color: VendorTheme.indigo),
                        ),
                      ),
                    ),
                  ),
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Dish Name *')),
                const SizedBox(height: 8),
                TextField(controller: descCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Description')),
                const SizedBox(height: 8),
                TextField(
                  controller: ingredientsCtrl,
                  decoration: const InputDecoration(labelText: 'Ingredients (comma-separated)'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: imageCtrl,
                  decoration: const InputDecoration(labelText: 'Food Image URL (https://...)'),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                          controller: priceCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Price (₹) *')),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                          controller: prepCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Prep (mins)')),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                          controller: stockCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Stock Qty')),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                          controller: thresholdCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Low Alert At')),
                    ),
                  ],
                ),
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
                  title: const Text('Vegetarian Dish'),
                  contentPadding: EdgeInsets.zero,
                ),
                CheckboxListTile(
                  value: isFeatured,
                  onChanged: (v) => setState(() => isFeatured = v ?? false),
                  title: const Text('Mark as Featured Today'),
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
                  'lowStockThreshold': int.tryParse(thresholdCtrl.text) ?? 5,
                  'prepTimeMinutes': int.tryParse(prepCtrl.text) ?? 15,
                  'categoryId': catId,
                  'isVeg': isVeg,
                  'isFeatured': isFeatured,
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
              child: Text(isEdit ? 'Save Dish' : 'Add Dish'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showCustomStockDialog(BuildContext context, Map<String, dynamic> inv) async {
    final deltaCtrl = TextEditingController(text: '10');
    final reasonCtrl = TextEditingController(text: 'Kitchen stock update');
    bool isAdd = true;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text('Adjust Stock • ${inv['foodName']}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Current Stock: ${inv['stock']}', style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: true, label: Text('Add (+)')),
                  ButtonSegment(value: false, label: Text('Reduce (-)')),
                ],
                selected: {isAdd},
                onSelectionChanged: (s) => setState(() => isAdd = s.first),
              ),
              const SizedBox(height: 10),
              TextField(controller: deltaCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Quantity')),
              const SizedBox(height: 8),
              TextField(controller: reasonCtrl, decoration: const InputDecoration(labelText: 'Reason')),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                final qty = int.tryParse(deltaCtrl.text.trim()) ?? 0;
                if (qty <= 0) return;
                final err = await ref.read(vendorOpsProvider.notifier).adjustInventory(
                      inv['foodItemId'].toString(),
                      isAdd ? qty : -qty,
                      reasonCtrl.text.trim().isEmpty ? 'Manual adjustment' : reasonCtrl.text.trim(),
                    );
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  if (err != null) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
                  }
                }
              },
              child: const Text('Apply'),
            ),
          ],
        ),
      ),
    );
  }

  void _showStockHistory(BuildContext context, Map<String, dynamic> inv) {
    final history = List<Map<String, dynamic>>.from(inv['history'] ?? []).reversed.toList();
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Text('Stock History • ${inv['foodName']}', style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          if (history.isEmpty)
            const Text('No stock updates recorded yet.', style: TextStyle(color: VendorTheme.muted))
          else
            ...history.map((h) {
              final d = (h['delta'] as num?)?.toInt() ?? 0;
              return ListTile(
                dense: true,
                leading: CircleAvatar(
                  radius: 16,
                  backgroundColor: d >= 0 ? VendorTheme.tealLight : const Color(0xFFFEF2F2),
                  child: Text(
                    d >= 0 ? '+$d' : '$d',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: d >= 0 ? VendorTheme.teal : VendorTheme.danger,
                    ),
                  ),
                ),
                title: Text('${h['reason'] ?? 'Update'} → Stock: ${h['newStock']}',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                subtitle: Text(h['timestamp']?.toString() ?? ''),
              );
            }),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ops = ref.watch(vendorOpsProvider);

    final filteredFoods = ops.foodItems.where((item) {
      if (_selectedCategoryId != null && item['categoryId'] != _selectedCategoryId) return false;
      if (_foodSearch.trim().isNotEmpty) {
        final q = _foodSearch.trim().toLowerCase();
        if (!item['name'].toString().toLowerCase().contains(q)) return false;
      }
      return true;
    }).toList();

    final lowCount = ops.inventory.where((i) => i['isLowStock'] == true && ((i['stock'] as num?) ?? 0) > 0).length;
    final outCount = ops.inventory.where((i) => ((i['stock'] as num?) ?? 0) == 0).length;

    final filteredInv = ops.inventory.where((inv) {
      final s = (inv['stock'] as num?)?.toInt() ?? 0;
      if (_invFilter == 'OUT') return s == 0;
      if (_invFilter == 'LOW') return inv['isLowStock'] == true || s == 0;
      return true;
    }).toList();

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Menu & Inventory'),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                onPressed: () => _showFoodModal(context, ops.categories),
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
            // TAB 1: MENU CATALOG
            Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                  child: TextField(
                    decoration: const InputDecoration(hintText: 'Search menu dishes...', prefixIcon: Icon(Icons.search_rounded)),
                    onChanged: (v) => setState(() => _foodSearch = v),
                  ),
                ),
                SizedBox(
                  height: 42,
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    scrollDirection: Axis.horizontal,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: const Text('All'),
                          selected: _selectedCategoryId == null,
                          onSelected: (_) => setState(() => _selectedCategoryId = null),
                        ),
                      ),
                      ...ops.categories.map((cat) => Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(cat['name'].toString()),
                              selected: _selectedCategoryId == cat['id'],
                              onSelected: (_) => setState(() => _selectedCategoryId = cat['id'].toString()),
                            ),
                          )),
                    ],
                  ),
                ),
                Expanded(
                  child: filteredFoods.isEmpty
                      ? const Center(child: Text('No menu items found.', style: TextStyle(color: VendorTheme.muted)))
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: filteredFoods.length,
                          itemBuilder: (_, idx) {
                            final item = filteredFoods[idx];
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
                                        width: 74,
                                        height: 74,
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
                                              const SizedBox(width: 10),
                                              InkWell(
                                                onTap: () => _showFoodModal(context, ops.categories, existing: item),
                                                child: const Text('Edit Dish',
                                                    style: TextStyle(fontSize: 12, color: VendorTheme.indigo, fontWeight: FontWeight.w700)),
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
                                          onChanged: (v) =>
                                              ref.read(vendorOpsProvider.notifier).toggleAvailability(item['id'].toString(), v),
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
                ),
              ],
            ),

            // TAB 2: LIVE INVENTORY
            Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: ChoiceChip(
                          label: Center(child: Text('All (${ops.inventory.length})')),
                          selected: _invFilter == 'ALL',
                          onSelected: (_) => setState(() => _invFilter = 'ALL'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ChoiceChip(
                          label: Center(child: Text('Low (${lowCount + outCount})')),
                          selected: _invFilter == 'LOW',
                          onSelected: (_) => setState(() => _invFilter = 'LOW'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ChoiceChip(
                          label: Center(child: Text('Out ($outCount)')),
                          selected: _invFilter == 'OUT',
                          onSelected: (_) => setState(() => _invFilter = 'OUT'),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: filteredInv.isEmpty
                      ? const Center(child: Text('No inventory items in this filter.', style: TextStyle(color: VendorTheme.muted)))
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: filteredInv.length,
                          itemBuilder: (_, idx) {
                            final inv = filteredInv[idx];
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
                                        IconButton(
                                          visualDensity: VisualDensity.compact,
                                          tooltip: 'Stock Update History',
                                          onPressed: () => _showStockHistory(context, inv),
                                          icon: const Icon(Icons.history_rounded, size: 19, color: VendorTheme.muted),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: low ? const Color(0xFFFEF2F2) : VendorTheme.tealLight,
                                            borderRadius: BorderRadius.circular(20),
                                          ),
                                          child: Text(
                                            stock == 0 ? 'OUT OF STOCK' : (low ? 'LOW: $stock' : 'IN STOCK: $stock'),
                                            style: TextStyle(
                                              color: low ? VendorTheme.danger : VendorTheme.teal,
                                              fontWeight: FontWeight.w800,
                                              fontSize: 11,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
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
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: OutlinedButton(
                                            onPressed: () => ref
                                                .read(vendorOpsProvider.notifier)
                                                .adjustInventory(inv['foodItemId'].toString(), 5, 'Restocked +5'),
                                            child: const Text('+5'),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: OutlinedButton(
                                            onPressed: () => ref
                                                .read(vendorOpsProvider.notifier)
                                                .adjustInventory(inv['foodItemId'].toString(), 15, 'Restocked +15'),
                                            child: const Text('+15'),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          flex: 2,
                                          child: ElevatedButton(
                                            onPressed: () => _showCustomStockDialog(context, inv),
                                            child: const Text('Adjust'),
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
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
