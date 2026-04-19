import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

extension PriorityColors on String {
  Color get priorityColor {
    switch (toLowerCase()) {
      case 'critical': return AppColors.critical;
      case 'high':     return const Color(0xFFFF6B35);
      case 'medium':   return AppColors.warning;
      default:         return AppColors.secondary;
    }
  }
}

class PriorityBadge extends StatelessWidget {
  final String priority;

  const PriorityBadge({super.key, required this.priority});

  @override
  Widget build(BuildContext context) {
    final color = priority.priorityColor;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        priority.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.5,
        ),
      ),
    );
  }
}
