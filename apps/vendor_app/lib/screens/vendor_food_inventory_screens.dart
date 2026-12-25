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
  String _invSearch = '';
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
    final foodById = {for (final f in ops.foodItems) f['id'].toString(): f};

    final filteredInv = ops.inventory.where((inv) {
      final s = (inv['stock'] as num?)?.toInt() ?? 0;
      if (_invFilter == 'OUT' && s != 0) return false;
      if (_invFilter == 'LOW' && !(inv['isLowStock'] == true || s == 0)) return false;
      if (_invSearch.trim().isNotEmpty) {
        final q = _invSearch.trim().toLowerCase();
        if (!inv['foodName'].toString().toLowerCase().contains(q)) return false;
      }
      return true;
    }).toList();

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        body: NestedScrollView(
          headerSliverBuilder: (_, __) => [
            SliverAppBar(
              pinned: true,
              expandedHeight: 114,
              backgroundColor: VendorTheme.navy,
              foregroundColor: Colors.white,
              flexibleSpace: FlexibleSpaceBar(
                background: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFF0F172A), Color(0xFF1E1B4B)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  padding: const EdgeInsets.fromLTRB(18, 44, 16, 48),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Menu & Live Inventory',
                            style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Manage dishes, pricing & real-time stock',
                            style: TextStyle(color: Color(0xFFC7D2FE), fontSize: 12),
                          ),
                        ],
                      ),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: VendorTheme.accent,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        ),
                        onPressed: () => _showFoodModal(context, ops.categories),
                        icon: const Icon(Icons.add_rounded, size: 17),
                        label: const Text('Add Dish', style: TextStyle(fontSize: 12.5)),
                      ),
                    ],
                  ),
                ),
              ),
              bottom: const TabBar(
                indicatorColor: VendorTheme.accent,
                indicatorWeight: 3,
                labelColor: Colors.white,
                unselectedLabelColor: Colors.white60,
                labelStyle: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                tabs: [
                  Tab(text: 'Menu Catalog'),
                  Tab(text: 'Live Inventory'),
                ],
              ),
            ),
          ],
          body: TabBarView(
            children: [
              // TAB 1: MENU CATALOG
              RefreshIndicator(
                onRefresh: () => ref.read(vendorOpsProvider.notifier).refreshAll(),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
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
                              label: Text('All (${ops.foodItems.length})'),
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
                          ? ListView(
                              children: const [
                                SizedBox(height: 80),
                                Center(child: Text('No menu items found.', style: TextStyle(color: VendorTheme.muted))),
                              ],
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: filteredFoods.length,
                              itemBuilder: (_, idx) {
                                final item = filteredFoods[idx];
                                final img = item['imageUrl']?.toString() ?? '';
                                final isAvail = item['isAvailable'] == true;
                                final isVeg = item['isVeg'] == true;
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(color: VendorTheme.border),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Row(
                                      children: [
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(14),
                                          child: Container(
                                            width: 78,
                                            height: 78,
                                            color: VendorTheme.indigoLight,
                                            child: img.isNotEmpty
                                                ? Image.network(
                                                    img,
                                                    fit: BoxFit.cover,
                                                    errorBuilder: (_, __, ___) => const Icon(Icons.fastfood_rounded, color: VendorTheme.indigo),
                                                  )
                                                : const Icon(Icons.fastfood_rounded, color: VendorTheme.indigo),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Container(
                                                    width: 10,
                                                    height: 10,
                                                    decoration: BoxDecoration(
                                                      color: isVeg ? VendorTheme.teal : VendorTheme.danger,
                                                      shape: BoxShape.circle,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 6),
                                                  Expanded(
                                                    child: Text(
                                                      item['name'].toString(),
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: VendorTheme.navy),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                '₹${item['price']} • ${item['prepTimeMinutes']}m • Stock: ${item['stock']}',
                                                style: const TextStyle(fontSize: 12.5, color: VendorTheme.muted, fontWeight: FontWeight.w600),
                                              ),
                                              const SizedBox(height: 8),
                                              Row(
                                                children: [
                                                  if (item['isFeatured'] == true)
                                                    Container(
                                                      margin: const EdgeInsets.only(right: 6),
                                                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                                      decoration: BoxDecoration(
                                                        color: VendorTheme.accentLight,
                                                        borderRadius: BorderRadius.circular(6),
                                                      ),
                                                      child: const Text(
                                                        'FEATURED',
                                                        style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: VendorTheme.accent),
                                                      ),
                                                    ),
                                                  InkWell(
                                                    onTap: () => _showFoodModal(context, ops.categories, existing: item),
                                                    child: Container(
                                                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                                                      decoration: BoxDecoration(
                                                        color: VendorTheme.indigoLight,
                                                        borderRadius: BorderRadius.circular(8),
                                                      ),
                                                      child: const Row(
                                                        children: [
                                                          Icon(Icons.edit_outlined, size: 12, color: VendorTheme.indigo),
                                                          SizedBox(width: 4),
                                                          Text('Edit',
                                                              style: TextStyle(fontSize: 11.5, color: VendorTheme.indigo, fontWeight: FontWeight.w700)),
                                                        ],
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                        Column(
                                          children: [
                                            Switch(
                                              value: isAvail,
                                              onChanged: (v) =>
                                                  ref.read(vendorOpsProvider.notifier).toggleAvailability(item['id'].toString(), v),
                                            ),
                                            IconButton(
                                              visualDensity: VisualDensity.compact,
                                              icon: const Icon(Icons.delete_outline_rounded, color: VendorTheme.danger, size: 19),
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
              ),

            // TAB 2: LIVE INVENTORY
            RefreshIndicator(
              onRefresh: () => ref.read(vendorOpsProvider.notifier).refreshAll(),
              child: Column(
                children: [
                  // Interactive Summary KPI Strip
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: Row(
                      children: [
                        _InvSummaryCard(
                          label: 'All Items',
                          count: ops.inventory.length,
                          icon: Icons.inventory_2_rounded,
                          color: VendorTheme.indigo,
                          selected: _invFilter == 'ALL',
                          onTap: () => setState(() => _invFilter = 'ALL'),
                        ),
                        const SizedBox(width: 8),
                        _InvSummaryCard(
                          label: 'Low Stock',
                          count: lowCount + outCount,
                          icon: Icons.warning_amber_rounded,
                          color: VendorTheme.warning,
                          selected: _invFilter == 'LOW',
                          onTap: () => setState(() => _invFilter = 'LOW'),
                        ),
                        const SizedBox(width: 8),
                        _InvSummaryCard(
                          label: 'Out of Stock',
                          count: outCount,
                          icon: Icons.remove_shopping_cart_rounded,
                          color: VendorTheme.danger,
                          selected: _invFilter == 'OUT',
                          onTap: () => setState(() => _invFilter = 'OUT'),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: TextField(
                      decoration: const InputDecoration(
                        hintText: 'Search inventory items...',
                        prefixIcon: Icon(Icons.search_rounded),
                      ),
                      onChanged: (v) => setState(() => _invSearch = v),
                    ),
                  ),
                  Expanded(
                    child: filteredInv.isEmpty
                        ? ListView(
                            children: const [
                              SizedBox(height: 80),
                              Center(
                                child: Column(
                                  children: [
                                    Icon(Icons.inventory_2_outlined, size: 42, color: VendorTheme.muted),
                                    SizedBox(height: 10),
                                    Text(
                                      'No inventory items match this filter.',
                                      style: TextStyle(color: VendorTheme.muted, fontWeight: FontWeight.w600),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                            itemCount: filteredInv.length,
                            itemBuilder: (_, idx) {
                              final inv = filteredInv[idx];
                              final int stock = (inv['stock'] as num?)?.toInt() ?? 0;
                              final int threshold = (inv['lowStockThreshold'] as num?)?.toInt() ?? 5;
                              final bool isOut = stock == 0;
                              final bool isLow = inv['isLowStock'] == true || isOut;
                              final Color statusColor = isOut
                                  ? VendorTheme.danger
                                  : (isLow ? VendorTheme.warning : VendorTheme.teal);
                              final double ratio = (stock / 50).clamp(0.0, 1.0);
                              final food = foodById[inv['foodItemId'].toString()];
                              final img = food?['imageUrl']?.toString() ?? '';

                              return Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: isOut
                                        ? VendorTheme.danger.withValues(alpha: 0.4)
                                        : (isLow ? VendorTheme.warning.withValues(alpha: 0.45) : VendorTheme.border),
                                  ),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          ClipRRect(
                                            borderRadius: BorderRadius.circular(12),
                                            child: Container(
                                              width: 52,
                                              height: 52,
                                              color: VendorTheme.indigoLight,
                                              child: img.isNotEmpty
                                                  ? Image.network(
                                                      img,
                                                      fit: BoxFit.cover,
                                                      errorBuilder: (_, __, ___) =>
                                                          const Icon(Icons.fastfood_rounded, color: VendorTheme.indigo),
                                                    )
                                                  : const Icon(Icons.fastfood_rounded, color: VendorTheme.indigo),
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  inv['foodName'].toString(),
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w800,
                                                    fontSize: 15,
                                                    color: VendorTheme.navy,
                                                  ),
                                                ),
                                                const SizedBox(height: 3),
                                                Row(
                                                  children: [
                                                    Container(
                                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                                      decoration: BoxDecoration(
                                                        color: statusColor.withValues(alpha: 0.12),
                                                        borderRadius: BorderRadius.circular(20),
                                                      ),
                                                      child: Text(
                                                        isOut ? 'OUT OF STOCK' : (isLow ? 'LOW STOCK' : 'IN STOCK'),
                                                        style: TextStyle(
                                                          color: statusColor,
                                                          fontWeight: FontWeight.w800,
                                                          fontSize: 10,
                                                        ),
                                                      ),
                                                    ),
                                                    const SizedBox(width: 8),
                                                    Text(
                                                      'Low alert ≤ $threshold',
                                                      style: const TextStyle(
                                                        fontSize: 11,
                                                        color: VendorTheme.muted,
                                                        fontWeight: FontWeight.w600,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),
                                          Column(
                                            crossAxisAlignment: CrossAxisAlignment.end,
                                            children: [
                                              Text(
                                                '$stock',
                                                style: TextStyle(
                                                  fontSize: 22,
                                                  fontWeight: FontWeight.w900,
                                                  color: statusColor,
                                                ),
                                              ),
                                              const Text(
                                                'units left',
                                                style: TextStyle(fontSize: 10.5, color: VendorTheme.muted, fontWeight: FontWeight.w600),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child: LinearProgressIndicator(
                                          value: ratio,
                                          minHeight: 7,
                                          backgroundColor: VendorTheme.bg,
                                          color: statusColor,
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      Container(
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                          color: VendorTheme.bg,
                                          borderRadius: BorderRadius.circular(12),
                                          border: Border.all(color: VendorTheme.border),
                                        ),
                                        child: Wrap(
                                          spacing: 6,
                                          runSpacing: 6,
                                          crossAxisAlignment: WrapCrossAlignment.center,
                                          alignment: WrapAlignment.spaceBetween,
                                          children: [
                                            Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                _StockQuickBtn(
                                                  icon: Icons.remove_circle_outline_rounded,
                                                  label: '-1 Use',
                                                  color: VendorTheme.danger,
                                                  onTap: () async {
                                                    final err = await ref
                                                        .read(vendorOpsProvider.notifier)
                                                        .adjustInventory(inv['foodItemId'].toString(), -1, 'Kitchen reduction');
                                                    if (context.mounted && err != null) {
                                                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
                                                    }
                                                  },
                                                ),
                                                const SizedBox(width: 6),
                                                _StockQuickBtn(
                                                  icon: Icons.add_circle_outline_rounded,
                                                  label: '+5 Add',
                                                  color: VendorTheme.teal,
                                                  onTap: () => ref
                                                      .read(vendorOpsProvider.notifier)
                                                      .adjustInventory(inv['foodItemId'].toString(), 5, 'Restocked +5'),
                                                ),
                                                const SizedBox(width: 6),
                                                _StockQuickBtn(
                                                  icon: Icons.add_circle_outline_rounded,
                                                  label: '+15 Add',
                                                  color: VendorTheme.teal,
                                                  onTap: () => ref
                                                      .read(vendorOpsProvider.notifier)
                                                      .adjustInventory(inv['foodItemId'].toString(), 15, 'Restocked +15'),
                                                ),
                                              ],
                                            ),
                                            Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                IconButton(
                                                  visualDensity: VisualDensity.compact,
                                                  tooltip: 'Stock Update History',
                                                  onPressed: () => _showStockHistory(context, inv),
                                                  icon: const Icon(Icons.history_rounded, color: VendorTheme.muted, size: 20),
                                                ),
                                                ElevatedButton.icon(
                                                  style: ElevatedButton.styleFrom(
                                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                                    minimumSize: Size.zero,
                                                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                                  ),
                                                  onPressed: () => _showCustomStockDialog(context, inv),
                                                  icon: const Icon(Icons.tune_rounded, size: 15),
                                                  label: const Text('Edit Stock', style: TextStyle(fontSize: 12)),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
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
            ),
          ],
        ),
      ),
    ),
    );
  }
}

class _InvSummaryCard extends StatelessWidget {
  final String label;
  final int count;
  final IconData icon;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  const _InvSummaryCard({
    required this.label,
    required this.count,
    required this.icon,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? color.withValues(alpha: 0.1) : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? color : VendorTheme.border,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(icon, color: color, size: 16),
                  Text(
                    '$count',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: color),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: VendorTheme.navy),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StockQuickBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _StockQuickBtn({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 11.5, color: color),
            ),
          ],
        ),
      ),
    );
  }
}
