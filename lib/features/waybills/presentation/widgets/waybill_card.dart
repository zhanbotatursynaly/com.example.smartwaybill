import 'package:flutter/material.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/waybill_models.dart';
import 'status_badge.dart';

class WaybillCard extends StatelessWidget {
  final WaybillModel waybill;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;

  const WaybillCard({
    super.key,
    required this.waybill,
    this.onTap,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: waybill.status == WaybillStatus.mismatch
                ? AppColors.error.withValues(alpha: 0.4)
                : waybill.status == WaybillStatus.ready
                    ? AppColors.success.withValues(alpha: 0.3)
                    : AppColors.border,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header row
              Row(
                children: [
                  _iconBox(waybill.status),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          waybill.title,
                          style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (waybill.documentNumber != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            '# ${waybill.documentNumber}',
                            style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                          ),
                        ],
                      ],
                    ),
                  ),
                  StatusBadge(status: waybill.status, small: true),
                  if (onDelete != null) ...[
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: onDelete,
                      child: const Icon(Icons.more_vert, color: AppColors.textMuted, size: 18),
                    ),
                  ],
                ],
              ),

              // Cargo details
              if (waybill.paperData != null || waybill.electronicData != null) ...[
                const SizedBox(height: 12),
                const Divider(color: AppColors.border, height: 1),
                const SizedBox(height: 12),
                Row(
                  children: [
                    if (waybill.paperData != null) ...[
                      _infoChip(
                        Icons.inventory_2_outlined,
                        waybill.paperData!.cargoName,
                        AppColors.textSecondary,
                      ),
                      const SizedBox(width: 12),
                      _infoChip(
                        Icons.scale_outlined,
                        '${waybill.paperData!.weight} ${waybill.paperData!.weightUnit}',
                        AppColors.textSecondary,
                      ),
                    ],
                    const Spacer(),
                    if (waybill.mismatchCount > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.error.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${waybill.mismatchCount} issue${waybill.mismatchCount > 1 ? "s" : ""}',
                          style: const TextStyle(fontSize: 11, color: AppColors.error, fontWeight: FontWeight.w600),
                        ),
                      ),
                  ],
                ),
              ],

              // Date
              const SizedBox(height: 10),
              Text(
                _formatDate(waybill.createdAt),
                style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _iconBox(String status) {
    Color color;
    IconData icon;
    switch (status) {
      case WaybillStatus.ready:
        color = AppColors.success; icon = Icons.check_circle_outline; break;
      case WaybillStatus.mismatch:
        color = AppColors.error; icon = Icons.warning_amber_outlined; break;
      case WaybillStatus.analyzing:
        color = AppColors.secondary; icon = Icons.search; break;
      case WaybillStatus.fixed:
        color = AppColors.warning; icon = Icons.edit_outlined; break;
      default:
        color = AppColors.textMuted; icon = Icons.description_outlined;
    }
    return Container(
      width: 40, height: 40,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, color: color, size: 20),
    );
  }

  Widget _infoChip(IconData icon, String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(fontSize: 12, color: color), maxLines: 1, overflow: TextOverflow.ellipsis),
      ],
    );
  }

  String _formatDate(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inDays == 0) return 'Today, ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    if (diff.inDays == 1) return 'Yesterday';
    return '${dt.day}/${dt.month}/${dt.year}';
  }
}
