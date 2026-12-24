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

    final paymentMethods = [
      ('MOCK', 'Express Mock', Icons.bolt_rounded),
      ('UPI', 'UPI / QR', Icons.qr_code_2_rounded),
      ('CARD', 'Corp / Card', Icons.credit_card_rounded),
      ('WALLET', 'Meal Wallet', Icons.account_balance_wallet_outlined),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Cart & Checkout'),
        actions: [
          if (cart.items.isNotEmpty)
            TextButton.icon(
              onPressed: () => ref.read(cartProvider.notifier).clearCart(),
              icon: const Icon(Icons.delete_outline, size: 17, color: PlatosTheme.danger),
              label: const Text('Clear', style: TextStyle(color: PlatosTheme.danger)),
            ),
        ],
      ),
      body: cart.items.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 84,
                      height: 84,
                      decoration: const BoxDecoration(color: PlatosTheme.accentLight, shape: BoxShape.circle),
                      child: const Icon(Icons.shopping_bag_outlined, size: 42, color: PlatosTheme.accent),
                    ),
                    const SizedBox(height: 16),
                    const Text('Your cafeteria tray is empty', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: PlatosTheme.navy)),
                    const SizedBox(height: 6),
                    const Text('Add fresh dishes from your office cafeteria menu to get started.',
                        textAlign: TextAlign.center, style: TextStyle(color: PlatosTheme.muted, fontSize: 13)),
                    const SizedBox(height: 18),
                    ElevatedButton(onPressed: () => context.go('/menu'), child: const Text('Browse Menu')),
                  ],
                ),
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
                            FoodImageBox(imageUrl: item['imageUrl'], size: 62, radius: 12),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(item['name'].toString(), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                                  const SizedBox(height: 3),
                                  Text('₹${item['unitPrice']} × ${item['quantity']}  =  ₹${item['lineTotal']}',
                                      style: const TextStyle(fontSize: 12.5, color: PlatosTheme.muted, fontWeight: FontWeight.w600)),
                                ],
                              ),
                            ),
                            Container(
                              decoration: BoxDecoration(
                                color: PlatosTheme.bg,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: PlatosTheme.border),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    icon: const Icon(Icons.remove, size: 17),
                                    onPressed: () => ref
                                        .read(cartProvider.notifier)
                                        .updateQuantity(item['itemId'].toString(), (item['quantity'] as int) - 1),
                                  ),
                                  Text('${item['quantity']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    icon: const Icon(Icons.add, size: 17, color: PlatosTheme.accent),
                                    onPressed: () => ref
                                        .read(cartProvider.notifier)
                                        .updateQuantity(item['itemId'].toString(), (item['quantity'] as int) + 1),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    )),
                const SizedBox(height: 10),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.schedule_rounded, color: PlatosTheme.accent, size: 18),
                            const SizedBox(width: 8),
                            const Text('Select Pickup Slot', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text('${activeCaf['name']} • ${auth.user?['name']}',
                            style: const TextStyle(fontSize: 12, color: PlatosTheme.muted)),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: slots
                              .map((s) => ChoiceChip(
                                    label: Text(s, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                                    selected: _pickupSlot == s,
                                    onSelected: (_) => setState(() => _pickupSlot = s),
                                  ))
                              .toList(),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _notesCtrl,
                          decoration: const InputDecoration(labelText: 'Kitchen Note (optional)', hintText: 'Cutlery, spice level...'),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Payment Method', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                        const SizedBox(height: 10),
                        GridView.count(
                          crossAxisCount: 2,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                          childAspectRatio: 2.8,
                          children: paymentMethods.map((m) {
                            final (code, label, icon) = m;
                            final selected = _paymentMode == code;
                            return InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: () => setState(() => _paymentMode = code),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10),
                                decoration: BoxDecoration(
                                  color: selected ? PlatosTheme.accentLight : PlatosTheme.bg,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: selected ? PlatosTheme.accent : PlatosTheme.border, width: selected ? 1.5 : 1),
                                ),
                                child: Row(
                                  children: [
                                    Icon(icon, size: 18, color: selected ? PlatosTheme.accent : PlatosTheme.muted),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(label,
                                          style: TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w700,
                                              color: selected ? PlatosTheme.accent : PlatosTheme.navy)),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue: _simulateOutcome,
                          decoration: const InputDecoration(labelText: 'Assessment Payment Simulation'),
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
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        _row('Item Subtotal', '₹${cart.subtotal.toStringAsFixed(2)}'),
                        _row('GST & Service Tax (5%)', '₹${cart.taxAmount.toStringAsFixed(2)}'),
                        const Divider(height: 18),
                        _row('Grand Total', '₹${cart.totalAmount.toStringAsFixed(2)}', bold: true),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _placing ? null : _placeOrder,
                  child: _placing
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : Text('Pay & Place Order • ₹${cart.totalAmount.toStringAsFixed(2)}'),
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
          Text(k, style: TextStyle(fontWeight: bold ? FontWeight.w800 : FontWeight.w500, fontSize: bold ? 15.5 : 13.5)),
          Text(v,
              style: TextStyle(
                  fontWeight: bold ? FontWeight.w900 : FontWeight.w600,
                  fontSize: bold ? 17 : 13.5,
                  color: bold ? PlatosTheme.accent : PlatosTheme.navy)),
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
      appBar: AppBar(title: const Text('Digital Pickup Pass')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isPending ? [const Color(0xFFD97706), const Color(0xFFB45309)] : [PlatosTheme.navy, PlatosTheme.navySoft],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              children: [
                Icon(isPending ? Icons.hourglass_top_rounded : Icons.verified_rounded, size: 52, color: PlatosTheme.accent),
                const SizedBox(height: 10),
                Text(
                  isPending ? 'Payment Pending Verification' : 'Order Confirmed!',
                  style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: Colors.white),
                ),
                const SizedBox(height: 4),
                Text('Order ${order['id']} • ${order['vendorName']}',
                    style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13)),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      const Text('SHOW OTP AT COUNTER', style: TextStyle(color: PlatosTheme.muted, fontSize: 10.5, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text(
                        '${order['pickupOtp']}',
                        style: const TextStyle(color: PlatosTheme.navy, fontSize: 32, fontWeight: FontWeight.w900, letterSpacing: 6),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Payment Receipt', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
                  const Divider(height: 18),
                  _info('Cafeteria', order['cafeteriaName'].toString()),
                  _info('Pickup Slot', order['pickupSlot'].toString()),
                  _info('Est. Prep Time', '${order['estimatedPrepMinutes'] ?? 15} mins'),
                  _info('Payment Status', '${order['paymentStatus']} (${order['paymentMode']})'),
                  if (payment != null) _info('Transaction Ref', payment!['transactionRef'].toString()),
                  const Divider(height: 18),
                  _info('Total Paid', '₹${order['totalAmount']}', bold: true),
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
            child: const Text('Track Live Order Status'),
          ),
        ],
      ),
    );
  }

  Widget _info(String k, String v, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(k, style: const TextStyle(color: PlatosTheme.muted, fontSize: 13)),
          Text(v, style: TextStyle(fontWeight: bold ? FontWeight.w900 : FontWeight.w700, fontSize: bold ? 16 : 13)),
        ],
      ),
    );
  }
}
