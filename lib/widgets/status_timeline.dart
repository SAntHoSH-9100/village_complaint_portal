import 'package:flutter/material.dart';

import '../core/constants/app_colors.dart';
import '../models/status_event.dart';

class StatusTimeline extends StatelessWidget {
  final List<StatusEvent> events;

  const StatusTimeline({super.key, required this.events});

  String _formatDate(DateTime date) {
    final local = date.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final year = local.year;
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$day/$month/$year $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    if (events.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Status Timeline',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 14,
            color: AppColors.navyDark,
          ),
        ),
        const SizedBox(height: 10),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: events.length,
          itemBuilder: (context, index) {
            final event = events[index];
            final isNewest = index == events.length - 1;
            final isLastItem = index == events.length - 1;
            final color = isNewest ? AppColors.primary : Colors.grey.shade500;

            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // TIMELINE COLUMN (DOT & VERTICAL LINE)
                SizedBox(
                  width: 20,
                  child: Column(
                    children: [
                      const SizedBox(height: 3),
                      Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: isNewest ? AppColors.primary : Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: color,
                            width: isNewest ? 3 : 2,
                          ),
                        ),
                      ),
                      if (!isLastItem)
                        Container(
                          width: 2,
                          height: 32,
                          color: Colors.grey.shade300,
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),

                // CONTENT COLUMN
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                event.newStatus,
                                style: TextStyle(
                                  fontWeight: isNewest
                                      ? FontWeight.bold
                                      : FontWeight.w600,
                                  fontSize: 13,
                                  color: isNewest
                                      ? AppColors.navyDark
                                      : Colors.grey.shade700,
                                ),
                              ),
                            ),
                            if (isNewest) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryLight,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  'Current',
                                  style: TextStyle(
                                    color: AppColors.primary,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _formatDate(event.changedAt),
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}
