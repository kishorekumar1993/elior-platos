import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/theme.dart';
import '../providers/app_providers.dart';
import '../widgets/common_widgets.dart';

class CartCheckoutScreen extends ConsumerStatefulWidget {
  const CartCheckoutScreen({super.key});

  @override
  ConsumerState<CartCheckoutScreen> createState() => _CartCheckoutScreenState();
}

class _CartCheckoutScreenState extends ConsumerState<CartCheckoutScreen> {
  String _pickupSlot = '13:00-13:15';
  String _paymentMode = 'MOCK';
  String _simulateOutcome = 'SUCCESS';
  final _notesCtrl = TextEditingController();
  bool _placing = false;

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _placeOrder() async {
    final catalog = ref.read(catalogProvider);
    final cart = ref.read(cartProvider);
    final cafId = cart.cafeteriaId ?? catalog.selectedCafeteriaId ?? 'CAF001';

    setState(() => _placing = true);
    try {
      final result = await ref.read(ordersProvider.notifier).checkout(
            cafeteriaId: cafId,
            pickupSlot: _pickupSlot,
            paymentMode: _paymentMode,
            simulateOutcome: _simulateOutcome,
            specialInstructions: _notesCtrl.text.trim(),
          );
      if (!mounted) return;
      final order = Map<String, dynamic>.from(result['order']);
      context.push('/receipt', extra: {'order': order, 'payment': result['payment']});
    } on DioException catch (e) {
      if (!mounted) return;
      final msg = e.response?.data?['message']?.toString() ?? 'Checkout failed';
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Payment / Checkout Alert'),
          content: Text(msg),
          actions: [
            ElevatedButton(onPressed: () => Navigator.pop(ctx), child: const Text('Retry')),
          ],
        ),
      );
    } finally {
      if (mounted) setState(() => _placing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    final catalog = ref.watch(catalogProvider);
    final auth = ref.watch(authProvider);

    final activeCaf = catalog.cafeterias.firstWhere(
      (c) => c['id'] == (cart.cafeteriaId ?? catalog.selectedCafeteriaId),
      orElse: () => <String, dynamic>{'name': 'Cafeteria', 'pickupSlots': ['13:00-13:15', '13:30-13:45']},
    );
    final slots = List<String>.from(activeCaf['pickupSlots'] ?? ['13:00-13:15']);
    if (!slots.contains(_pickupSlot) && slots.isNotEmpty) {
      _pickupSlot = slots.first;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Cart & Checkout'),
        actions: [
          if (cart.items.isNotEmpty)
            TextButton(
              onPressed: () => ref.read(cartProvider.notifier).clearCart(),
              child: const Text('Clear'),
            ),
        ],
      ),
      body: cart.items.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.shopping_bag_outlined, size: 60, color: PlatosTheme.muted),
                  const SizedBox(height: 12),
                  const Text('Your cafeteria cart is empty', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                  const SizedBox(height: 12),
                  ElevatedButton(onPressed: () => context.go('/menu'), child: const Text('Browse Menu')),
                ],
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                ...cart.items.map((item) => Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            FoodImageBox(imageUrl: item['imageUrl'], size: 56),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(item['name'].toString(), style: const TextStyle(fontWeight: FontWeight.w700)),
                                  Text('₹${item['unitPrice']} each • Line: ₹${item['lineTotal']}',
                                      style: const TextStyle(fontSize: 12, color: PlatosTheme.muted)),
                                ],
                              ),
                            ),
                            Row(
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.remove_circle_outline),
                                  onPressed: () => ref
                                      .read(cartProvider.notifier)
                                      .updateQuantity(item['itemId'].toString(), (item['quantity'] as int) - 1),
                                ),
                                Text('${item['quantity']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                                IconButton(
                                  icon: const Icon(Icons.add_circle_outline),
                                  onPressed: () => ref
                                      .read(cartProvider.notifier)
                                      .updateQuantity(item['itemId'].toString(), (item['quantity'] as int) + 1),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    )),
                const SizedBox(height: 10),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Pickup Details', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                        const SizedBox(height: 6),
                        Text('Employee: ${auth.user?['name']} (${auth.user?['employeeId']})',
                            style: const TextStyle(fontSize: 12.5, color: PlatosTheme.muted)),
                        Text('Location: ${activeCaf['name']}',
                            style: const TextStyle(fontSize: 12.5, color: PlatosTheme.muted)),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          initialValue: _pickupSlot,
                          decoration: const InputDecoration(labelText: 'Select Pickup Slot'),
                          items: slots.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                          onChanged: (v) {
                            if (v != null) setState(() => _pickupSlot = v);
                          },
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _notesCtrl,
                          decoration: const InputDecoration(labelText: 'Order Instructions (optional)'),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Simulated Payment (Assessment)', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          initialValue: _paymentMode,
                          decoration: const InputDecoration(labelText: 'Payment Method'),
                          items: ['MOCK', 'UPI', 'CARD', 'WALLET']
                              .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setState(() => _paymentMode = v);
                          },
                        ),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          initialValue: _simulateOutcome,
                          decoration: const InputDecoration(labelText: 'Simulated Outcome'),
                          items: const [
                            DropdownMenuItem(value: 'SUCCESS', child: Text('Simulate Payment SUCCESS')),
                            DropdownMenuItem(value: 'PENDING', child: Text('Simulate Payment PENDING')),
                            DropdownMenuItem(value: 'FAILURE', child: Text('Simulate Payment FAILURE')),
                          ],
                          onChanged: (v) {
                            if (v != null) setState(() => _simulateOutcome = v);
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        _row('Subtotal', '₹${cart.subtotal.toStringAsFixed(2)}'),
                        _row('Applicable Tax (5%)', '₹${cart.taxAmount.toStringAsFixed(2)}'),
                        const Divider(),
                        _row('Total Payable', '₹${cart.totalAmount.toStringAsFixed(2)}', bold: true),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _placing ? null : _placeOrder,
                  child: _placing
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : Text('Pay & Confirm Order • ₹${cart.totalAmount.toStringAsFixed(2)}'),
                ),
              ],
            ),
    );
  }

  Widget _row(String k, String v, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(k, style: TextStyle(fontWeight: bold ? FontWeight.w800 : FontWeight.w500, fontSize: bold ? 15 : 13.5)),
          Text(v, style: TextStyle(fontWeight: bold ? FontWeight.w800 : FontWeight.w600, fontSize: bold ? 16 : 13.5)),
        ],
      ),
    );
  }
}

class ReceiptScreen extends ConsumerWidget {
  final Map<String, dynamic> order;
  final Map<String, dynamic>? payment;

  const ReceiptScreen({super.key, required this.order, this.payment});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool isPending = order['paymentStatus'] == 'PENDING';
    return Scaffold(
      appBar: AppBar(title: const Text('Order Confirmation & Receipt')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            color: isPending ? const Color(0xFFFFFBEB) : const Color(0xFFF0FDFA),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Icon(
                    isPending ? Icons.hourglass_top : Icons.check_circle,
                    size: 56,
                    color: isPending ? PlatosTheme.warning : PlatosTheme.teal,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    isPending ? 'Payment Pending Verification' : 'Order Placed Successfully!',
                    style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  Text('Order Number: ${order['id']}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    decoration: BoxDecoration(
                      color: PlatosTheme.navy,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        const Text('PICKUP OTP CODE', style: TextStyle(color: Colors.white70, fontSize: 11)),
                        Text(
                          '${order['pickupOtp']}',
                          style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: 4),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Receipt Details', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                  const Divider(),
                  Text('Vendor: ${order['vendorName']}'),
                  Text('Cafeteria: ${order['cafeteriaName']}'),
                  Text('Pickup Slot: ${order['pickupSlot']}'),
                  Text('Est. Prep Time: ${order['estimatedPrepMinutes'] ?? 15} mins'),
                  Text('Payment Status: ${order['paymentStatus']} (${order['paymentMode']})'),
                  if (payment != null) Text('Transaction Ref: ${payment!['transactionRef']}'),
                  const Divider(),
                  Text('Total Amount: ₹${order['totalAmount']}',
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          if (isPending) ...[
            ElevatedButton(
              onPressed: () async {
                await ref.read(ordersProvider.notifier).completePendingPayment(order['id'].toString());
                if (context.mounted) context.go('/orders');
              },
              child: const Text('Complete Simulated Payment Now'),
            ),
            const SizedBox(height: 10),
          ],
          ElevatedButton(
            onPressed: () => context.go('/orders'),
            child: const Text('Track Order Live'),
          ),
        ],
      ),
    );
  }
}
