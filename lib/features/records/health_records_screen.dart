import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/bottom_nav_bar.dart';
import '../../core/widgets/chip_tag.dart';
import '../../core/widgets/glass_app_bar.dart';
import '../../core/widgets/gradient_button.dart';
import '../../core/widgets/section_header.dart';

class HealthRecordsScreen extends StatelessWidget {
  const HealthRecordsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: GlassAppBar(title: 'Health Records'),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          // ── Upload prescription CTA ──────────────────────────────────────
          AppCard(
            color: AppColors.primaryContainer.withAlpha(120),
            padding: const EdgeInsets.all(16),
            onTap: () => context.push(AppRoutes.prescriptionUpload),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withAlpha(20),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.upload_rounded,
                      color: AppColors.primary, size: 24),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Upload Prescription',
                          style: AppTypography.titleSmall),
                      const SizedBox(height: 2),
                      Text('AI extracts medicine details automatically',
                          style: AppTypography.bodySmall),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded,
                    color: AppColors.primary),
              ],
            ),
          ),
          const SizedBox(height: 24),

          SectionHeader(
            title: 'Recent Records',
            onSeeAll: () {},
          ),
          ..._records.map(
            (r) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: AppCard(
                onTap: () {},
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: r.color.withAlpha(20),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(r.icon, color: r.color, size: 24),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(r.title, style: AppTypography.titleSmall),
                          const SizedBox(height: 2),
                          Text(r.date, style: AppTypography.bodySmall),
                        ],
                      ),
                    ),
                    ChipTag(label: r.type),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          GradientButton(
            label: 'Upload New Document',
            icon: Icons.add_rounded,
            onPressed: () => context.push(AppRoutes.prescriptionUpload),
          ),
          const SizedBox(height: 16),
        ],
      ),
      bottomNavigationBar: SwasthyaBottomNav(
        currentIndex: 2,
        onTap: (i) {
          if (i == 0) context.go(AppRoutes.home);
          if (i == 1) context.go(AppRoutes.aiChatbot);
          if (i == 3) context.go(AppRoutes.profile);
        },
      ),
    );
  }
}

const _records = [
  (
    title: 'Blood Test Report',
    date: '28 Mar 2026',
    type: 'Lab',
    icon: Icons.science_rounded,
    color: AppColors.tertiary,
  ),
  (
    title: 'Prescription — Dr. Priya',
    date: '20 Mar 2026',
    type: 'Rx',
    icon: Icons.medication_rounded,
    color: AppColors.primary,
  ),
  (
    title: 'Chest X-Ray',
    date: '10 Mar 2026',
    type: 'Scan',
    icon: Icons.image_rounded,
    color: Color(0xFF6750A4),
  ),
];
