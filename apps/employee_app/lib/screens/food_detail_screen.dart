import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/theme.dart';
import '../providers/app_providers.dart';
import '../widgets/common_widgets.dart';

class FoodDetailScreen extends ConsumerStatefulWidget {
  final String foodItemId;
  const FoodDetailScreen({super.key, required this.foodItemId});

  @override
  ConsumerState<FoodDetailScreen> createState() => _FoodDetailScreenState();
}

class _FoodDetailScreenState extends ConsumerState<FoodDetailScreen> {
  int _qty = 1;
  final Map<String, Map<String, dynamic>> _selectedCustomizations = {};
  final _notesCtrl = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final catalog = ref.watch(catalogProvider);
    final item = catalog.foodItems.firstWhere(
      (f) => f['id'] == widget.foodItemId,
      orElse: () => <String, dynamic>{},
    );

    if (item.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Food Details')),
        body: const Center(child: Text('Food item not found')),
      );
    }

    final ingredients = List<String>.from(item['ingredients'] ?? []);
    final allergens = List<String>.from(item['allergens'] ?? []);
    final customizations = List<Map<String, dynamic>>.from(item['customizations'] ?? []);
    final bool available = item['isAvailable'] == true && ((item['stock'] as num?) ?? 0) > 0;
    final extraPrice = _selectedCustomizations.values.fold<double>(
      0,
      (sum, c) => sum + ((c['extraPrice'] as num?)?.toDouble() ?? 0),
    );
    final total = (((item['price'] as num).toDouble()) + extraPrice) * _qty;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 260,
            pinned: true,
            backgroundColor: PlatosTheme.navy,
            foregroundColor: Colors.white,
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  FoodImageBox(imageUrl: item['imageUrl'], size: 260, radius: 0),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.black.withValues(alpha: 0.35), Colors.transparent, Colors.black.withValues(alpha: 0.65)],
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 14,
                    left: 16,
                    right: 16,
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              VegIndicator(isVeg: item['isVeg'] == true),
                              const SizedBox(width: 6),
                              Text(item['isVeg'] == true ? 'PURE VEG' : 'NON-VEG',
                                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: PlatosTheme.navy)),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(color: PlatosTheme.navy.withValues(alpha: 0.85), borderRadius: BorderRadius.circular(20)),
                          child: Text('${item['prepTimeMinutes']} min • ${item['calories'] ?? 350} kcal',
                              style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(18),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        item['name'].toString(),
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: PlatosTheme.navy),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text('₹${item['price']}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: PlatosTheme.accent)),
                  ],
                ),
                const SizedBox(height: 6),
                Text('Available Stock: ${item['stock']} portions',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: available ? PlatosTheme.teal : PlatosTheme.danger)),
                const SizedBox(height: 12),
                Text(item['description']?.toString() ?? '', style: const TextStyle(fontSize: 14.5, height: 1.45, color: Color(0xFF334155))),
                if (allergens.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFFECACA)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.warning_amber_rounded, color: PlatosTheme.danger, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text('Allergen Notice: Contains ${allergens.join(', ')}',
                              style: const TextStyle(fontSize: 12.5, color: PlatosTheme.danger, fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                  ),
                ],
                if (ingredients.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  const Text('Fresh Ingredients', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5, color: PlatosTheme.navy)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: ingredients
                        .map((ing) => Chip(
                              backgroundColor: Colors.white,
                              side: const BorderSide(color: PlatosTheme.border),
                              label: Text(ing, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                            ))
                        .toList(),
                  ),
                ],
                if (customizations.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  const Text('Customize Your Meal', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5, color: PlatosTheme.navy)),
                  ...customizations.map((group) {
                    final gName = group['name'].toString();
                    final options = List<Map<String, dynamic>>.from(group['options'] ?? []);
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 10),
                        Text(gName, style: const TextStyle(fontSize: 13, color: PlatosTheme.muted, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          children: options.map((opt) {
                            final label = opt['label'].toString();
                            final extra = (opt['extraPrice'] as num?)?.toDouble() ?? 0;
                            final selected = _selectedCustomizations[gName]?['option'] == label;
                            return ChoiceChip(
                              label: Text(extra > 0 ? '$label (+₹$extra)' : label),
                              selected: selected,
                              onSelected: (isSel) {
                                setState(() {
                                  if (isSel) {
                                    _selectedCustomizations[gName] = {'name': gName, 'option': label, 'extraPrice': extra};
                                  } else {
                                    _selectedCustomizations.remove(gName);
                                  }
                                });
                              },
                            );
                          }).toList(),
                        ),
                      ],
                    );
                  }),
                ],
                const SizedBox(height: 18),
                TextField(
                  controller: _notesCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Cooking Instructions (optional)',
                    hintText: 'e.g., Less oil, extra chutney, no onion...',
                  ),
                ),
                const SizedBox(height: 80),
              ]),
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: EdgeInsets.fromLTRB(16, 12, 16, MediaQuery.of(context).padding.bottom + 12),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: PlatosTheme.border)),
        ),
        child: Row(
          children: [
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: PlatosTheme.border),
                borderRadius: BorderRadius.circular(12),
                color: PlatosTheme.bg,
              ),
              child: Row(
                children: [
                  IconButton(onPressed: _qty > 1 ? () => setState(() => _qty--) : null, icon: const Icon(Icons.remove)),
                  Text('$_qty', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  IconButton(
                    onPressed: _qty < ((item['stock'] as num?)?.toInt() ?? 1) ? () => setState(() => _qty++) : null,
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: (!available || _submitting)
                    ? null
                    : () async {
                        setState(() => _submitting = true);
                        final err = await ref.read(cartProvider.notifier).addItem(
                              foodItemId: item['id'] as String,
                              quantity: _qty,
                              customizations: _selectedCustomizations.values.toList(),
                              specialInstructions: _notesCtrl.text.trim(),
                            );
                        setState(() => _submitting = false);
                        if (!context.mounted) return;
                        if (err != null) {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Added to cart')));
                          context.go('/cart');
                        }
                      },
                child: Text(available ? 'Add to Cart • ₹${total.toStringAsFixed(0)}' : 'Out of Stock'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
