import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../models/shipment.dart';

class StatusChip extends StatelessWidget {
  final ShipmentStatus status;
  const StatusChip({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      ShipmentStatus.delivered => AppColors.success,
      ShipmentStatus.inTransit => AppColors.secondary,
      ShipmentStatus.pickedUp => AppColors.accent,
      ShipmentStatus.unsuccessful => AppColors.error,
      ShipmentStatus.cancelled => AppColors.textMuted,
    };
    final label = switch (status) {
      ShipmentStatus.delivered => 'Delivered',
      ShipmentStatus.inTransit => 'In-transit',
      ShipmentStatus.pickedUp => 'Picked up',
      ShipmentStatus.unsuccessful => 'Unsuccessful',
      ShipmentStatus.cancelled => 'Cancelled',
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 13),
      ),
    );
  }
}
