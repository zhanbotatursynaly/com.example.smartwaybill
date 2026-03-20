import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../models/shipment.dart';

class ShipmentTimeline extends StatelessWidget {
  final List<ShipmentTimelineEntry> timeline;
  const ShipmentTimeline({super.key, required this.timeline});

  @override
  Widget build(BuildContext context) {
    if (timeline.isEmpty) {
      return const Text('No timeline updates yet.', style: TextStyle(color: AppColors.textSecondary));
    }

    return Column(
      children: timeline.asMap().entries.map((entry) {
        final index = entry.key;
        final item = entry.value;
        final isLast = index == timeline.length - 1;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              children: [
                Container(width: 12, height: 12, decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle)),
                if (!isLast)
                  Container(width: 2, height: 44, color: AppColors.border),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.title, style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 3),
                    Text(item.details, style: const TextStyle(color: AppColors.textSecondary)),
                    const SizedBox(height: 3),
                    Text(DateFormat('dd MMM, HH:mm').format(item.timestamp), style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                  ],
                ),
              ),
            ),
          ],
        );
      }).toList(),
    );
  }
}
