import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import 'app_card.dart';

/// Selectable language option tile with flag emoji, name, subtitle.
/// Wraps AppCard so it gets the standard shadow + radius treatment.
class LanguageOptionTile extends StatelessWidget {
  const LanguageOptionTile({
    super.key,
    required this.flag,
    required this.languageName,
    required this.subtitle,
    required this.isSelected,
    required this.onTap,
  });

  final String flag;
  final String languageName;
  final String subtitle;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      color: isSelected
          ? AppColors.primary.withAlpha(15)
          : AppColors.surfaceContainerLowest,
      shadows: isSelected
          ? [
              BoxShadow(
                color: AppColors.primary.withAlpha(30),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ]
          : null,
      child: Row(
        children: [
          // Flag
          Text(flag, style: const TextStyle(fontSize: 32)),
          const SizedBox(width: 16),
          // Labels
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  languageName,
                  style: AppTypography.titleSmall.copyWith(
                    color: isSelected ? AppColors.primary : AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(subtitle, style: AppTypography.labelSmall),
              ],
            ),
          ),
          // Selection indicator
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: isSelected ? AppColors.primary : AppColors.outlineVariant,
                width: isSelected ? 6 : 2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
