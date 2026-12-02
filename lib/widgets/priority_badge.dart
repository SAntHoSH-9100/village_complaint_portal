import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';

class PriorityBadge extends StatelessWidget {
  final String priority;

  const PriorityBadge({super.key, required this.priority});

  @override
  Widget build(BuildContext context) {
    Color color;

    switch (priority) {
      case 'High':
        color = AppColors.highPriority;
        break;
      case 'Low':
        color = AppColors.lowPriority;
        break;
      default:
        color = AppColors.mediumPriority;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            priority == 'High' ? Icons.priority_high : Icons.flag,
            size: 17,
            color: color,
          ),
          const SizedBox(width: 5),
          Text(
            priority,
            style: TextStyle(color: color, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}
