import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

enum ChipTagVariant { primary, surface, tertiary, error }

/// Pill-shaped label tag used throughout the app.
/// Variants: primary (orange), surface (grey), tertiary (teal), error (red).
class ChipTag extends StatelessWidget {
  const ChipTag({
    super.key,
    required this.label,
    this.variant = ChipTagVariant.surface,
    this.onTap,
    this.leadingIcon,
  });

  final String label;
  final ChipTagVariant variant;
  final VoidCallback? onTap;
  final IconData? leadingIcon;

  Color get _bgColor => switch (variant) {
        ChipTagVariant.primary => AppColors.primary.withAlpha(20),
        ChipTagVariant.surface => AppColors.surfaceContainer,
        ChipTagVariant.tertiary => AppColors.tertiary.withAlpha(20),
        ChipTagVariant.error => AppColors.error.withAlpha(20),
      };

  Color get _textColor => switch (variant) {
        ChipTagVariant.primary => AppColors.primary,
        ChipTagVariant.surface => AppColors.onSurface,
        ChipTagVariant.tertiary => AppColors.tertiary,
        ChipTagVariant.error => AppColors.error,
      };

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 28,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: _bgColor,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (leadingIcon != null) ...[
              Icon(leadingIcon, size: 14, color: _textColor),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: AppTypography.labelSmall.copyWith(
                color: _textColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
