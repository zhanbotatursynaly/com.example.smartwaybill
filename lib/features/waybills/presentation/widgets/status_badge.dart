import 'package:flutter/material.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_theme.dart';

class StatusBadge extends StatelessWidget {
  final String status;
  final bool small;
  const StatusBadge({super.key, required this.status, this.small = false});

  @override
  Widget build(BuildContext context) {
    final config = _config(status);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: small ? 8 : 10,
        vertical: small ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: config.bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: config.border, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: small ? 5 : 6,
            height: small ? 5 : 6,
            decoration: BoxDecoration(color: config.dot, shape: BoxShape.circle),
          ),
          SizedBox(width: small ? 4 : 5),
          Text(
            status.replaceAll('_', ' ').toUpperCase(),
            style: TextStyle(
              fontSize: small ? 10 : 11,
              fontWeight: FontWeight.w600,
              color: config.text,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }

  _StatusConfig _config(String s) {
    switch (s) {
      case WaybillStatus.draft:
        return _StatusConfig(
          bg: AppColors.textMuted.withValues(alpha: 0.15),
          border: AppColors.textMuted.withValues(alpha: 0.3),
          dot: AppColors.textMuted,
          text: AppColors.textMuted,
        );
      case WaybillStatus.analyzing:
        return _StatusConfig(
          bg: AppColors.secondary.withValues(alpha: 0.1),
          border: AppColors.secondary.withValues(alpha: 0.3),
          dot: AppColors.secondary,
          text: AppColors.secondary,
        );
      case WaybillStatus.mismatch:
        return _StatusConfig(
          bg: AppColors.error.withValues(alpha: 0.1),
          border: AppColors.error.withValues(alpha: 0.3),
          dot: AppColors.error,
          text: AppColors.error,
        );
      case WaybillStatus.fixed:
        return _StatusConfig(
          bg: AppColors.warning.withValues(alpha: 0.1),
          border: AppColors.warning.withValues(alpha: 0.3),
          dot: AppColors.warning,
          text: AppColors.warning,
        );
      case WaybillStatus.ready:
        return _StatusConfig(
          bg: AppColors.success.withValues(alpha: 0.1),
          border: AppColors.success.withValues(alpha: 0.3),
          dot: AppColors.success,
          text: AppColors.success,
        );
      default:
        return _StatusConfig(
          bg: AppColors.surface.withValues(alpha: 0.1),
          border: AppColors.surface.withValues(alpha: 0.3),
          dot: AppColors.textSecondary,
          text: AppColors.textSecondary,
        );
    }
  }
}

class _StatusConfig {
  final Color bg, border, dot, text;
  const _StatusConfig({required this.bg, required this.border, required this.dot, required this.text});
}
