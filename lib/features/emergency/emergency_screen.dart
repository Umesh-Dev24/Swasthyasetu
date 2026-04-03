import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/glass_app_bar.dart';

class EmergencyScreen extends StatelessWidget {
  const EmergencyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: GlassAppBar(
        title: 'Emergency Hub',
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const SizedBox(height: 24),
            // SOS button
            Center(
              child: GestureDetector(
                child: Container(
                  width: 160,
                  height: 160,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.errorContainer,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.error.withAlpha(60),
                        blurRadius: 32,
                        spreadRadius: 8,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.sos_rounded,
                          size: 56, color: AppColors.error),
                      const SizedBox(height: 8),
                      Text('Hold to Call',
                          style: AppTypography.labelMedium
                              .copyWith(color: AppColors.error)),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 40),
            AppCard(
              child: Row(
                children: [
                  const Icon(Icons.location_on_rounded,
                      color: AppColors.tertiary, size: 24),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Your Location', style: AppTypography.titleSmall),
                        const SizedBox(height: 4),
                        Text('17.3850° N, 78.4867° E',
                            style: AppTypography.bodySmall),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: AppCard(
                    onTap: () {},
                    child: Column(
                      children: [
                        const Icon(Icons.local_hospital_rounded,
                            color: AppColors.error, size: 32),
                        const SizedBox(height: 8),
                        Text('Ambulance',
                            style: AppTypography.labelMedium,
                            textAlign: TextAlign.center),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AppCard(
                    onTap: () {},
                    child: Column(
                      children: [
                        const Icon(Icons.video_call_rounded,
                            color: AppColors.primary, size: 32),
                        const SizedBox(height: 8),
                        Text('Doctor',
                            style: AppTypography.labelMedium,
                            textAlign: TextAlign.center),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AppCard(
                    onTap: () {},
                    child: Column(
                      children: [
                        const Icon(Icons.people_rounded,
                            color: AppColors.tertiary, size: 32),
                        const SizedBox(height: 8),
                        Text('Family',
                            style: AppTypography.labelMedium,
                            textAlign: TextAlign.center),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
