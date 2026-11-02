import 'package:flutter/material.dart';

class StatusBadge extends StatelessWidget {
  final String label;
  final Color color;

  const StatusBadge({super.key, required this.label, required this.color});

  static Color paymentColor(String? paymentStatus) {
    return paymentStatus == "paid" ? Colors.green : Colors.red.shade600;
  }

  static Color deliveryColor(String? deliveryStatus) {
    switch (deliveryStatus) {
      case "delivered":
        return Colors.green;
      case "on_the_way":
        return Colors.blue.shade600;
      case "confirmed":
        return Colors.indigo.shade400;
      default:
        return Colors.orange.shade700;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
