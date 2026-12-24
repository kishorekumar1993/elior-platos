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
      appBar: AppBar(title: Text(item['name'].toString())),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(child: FoodImageBox(imageUrl: item['imageUrl'], size: 220, radius: 16)),
          const SizedBox(height: 16),
          Row(
            children: [
              VegIndicator(isVeg: item['isVeg'] == true),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  item['name'].toString(),
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
              ),
              Text('₹${item['price']}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: PlatosTheme.accent)),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Prep time: ${item['prepTimeMinutes']} min • In Stock: ${item['stock']}${item['calories'] != null ? ' • ${item['calories']} kcal' : ''}',
            style: const TextStyle(fontSize: 12.5, color: PlatosTheme.muted, fontWeight: FontWeight.w600),
          ),
          if (allergens.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Allergens: ${allergens.join(', ')}',
              style: const TextStyle(fontSize: 12, color: PlatosTheme.danger, fontWeight: FontWeight.w600),
            ),
          ],
          const SizedBox(height: 10),
          Text(item['description']?.toString() ?? '', style: const TextStyle(fontSize: 14, height: 1.4)),
          if (ingredients.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text('Ingredients', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: ingredients.map((ing) => Chip(label: Text(ing, style: const TextStyle(fontSize: 12)))).toList(),
            ),
          ],
          if (customizations.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text('Customizations', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
            ...customizations.map((group) {
              final gName = group['name'].toString();
              final options = List<Map<String, dynamic>>.from(group['options'] ?? []);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),
                  Text(gName, style: const TextStyle(fontSize: 13, color: PlatosTheme.muted, fontWeight: FontWeight.w600)),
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
                              _selectedCustomizations[gName] = {
                                'name': gName,
                                'option': label,
                                'extraPrice': extra,
                              };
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
          const SizedBox(height: 16),
          TextField(
            controller: _notesCtrl,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Special Instructions (optional)',
              hintText: 'e.g., Less oil, no onion, extra chutney...',
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: PlatosTheme.border),
                  borderRadius: BorderRadius.circular(10),
                  color: Colors.white,
                ),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: _qty > 1 ? () => setState(() => _qty--) : null,
                      icon: const Icon(Icons.remove),
                    ),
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
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Added to cart')),
                            );
                            context.go('/cart');
                          }
                        },
                  child: Text(available ? 'Add to Cart • ₹${total.toStringAsFixed(0)}' : 'Currently Out of Stock'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
