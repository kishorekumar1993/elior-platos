import 'package:flutter/material.dart';
import '../core/theme.dart';

class VegIndicator extends StatelessWidget {
  final bool isVeg;
  const VegIndicator({super.key, required this.isVeg});

  @override
  Widget build(BuildContext context) {
    final color = isVeg ? PlatosTheme.teal : PlatosTheme.danger;
    return Container(
      width: 16,
      height: 16,
      decoration: BoxDecoration(
        border: Border.all(color: color, width: 1.5),
        borderRadius: BorderRadius.circular(3),
      ),
      child: Center(
        child: Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
      ),
    );
  }
}

class OrderStatusBadge extends StatelessWidget {
  final String status;
  const OrderStatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    switch (status.toUpperCase()) {
      case 'READY FOR PICKUP':
      case 'COMPLETED':
      case 'SUCCESS':
        bg = const Color(0xFFF0FDFA);
        fg = PlatosTheme.teal;
        break;
      case 'PREPARING':
      case 'PAYMENT_PENDING':
      case 'PENDING':
        bg = const Color(0xFFFFFBEB);
        fg = PlatosTheme.warning;
        break;
      case 'REJECTED':
      case 'CANCELLED':
      case 'FAILED':
        bg = const Color(0xFFFEF2F2);
        fg = PlatosTheme.danger;
        break;
      default:
        bg = const Color(0xFFEEF2FF);
        fg = PlatosTheme.indigo;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Text(
        status,
        style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class FoodImageBox extends StatelessWidget {
  final String? imageUrl;
  final double size;
  final double radius;

  const FoodImageBox({super.key, this.imageUrl, this.size = 76, this.radius = 12});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Container(
        width: size,
        height: size,
        color: const Color(0xFFFFF7ED),
        child: imageUrl != null && imageUrl!.isNotEmpty
            ? Image.network(
                imageUrl!,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const Icon(Icons.restaurant, color: PlatosTheme.accent, size: 30),
              )
            : const Icon(Icons.restaurant, color: PlatosTheme.accent, size: 30),
      ),
    );
  }
}
