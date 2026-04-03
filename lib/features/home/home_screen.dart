import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_gradients.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/bottom_nav_bar.dart';
import '../../core/widgets/chip_tag.dart';
import '../../core/widgets/metric_card.dart';
import '../../core/widgets/section_header.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _navIndex = 0;

  void _onNavTap(int index) {
    setState(() => _navIndex = index);
    switch (index) {
      case 0:
        break;
      case 1:
        context.go(AppRoutes.aiChatbot);
      case 2:
        context.go(AppRoutes.healthRecords);
      case 3:
        context.go(AppRoutes.profile);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          // Hero header
          SliverToBoxAdapter(
            child: Container(
              padding: const EdgeInsets.fromLTRB(24, 56, 24, 32),
              decoration: const BoxDecoration(
                gradient: AppGradients.hero,
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Hello, Umesh 👋',
                            style: AppTypography.titleLarge.copyWith(
                              color: AppColors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'How are you feeling today?',
                            style: AppTypography.bodyMedium.copyWith(
                              color: AppColors.white.withAlpha(200),
                            ),
                          ),
                        ],
                      ),
                      CircleAvatar(
                        radius: 22,
                        backgroundColor: AppColors.white.withAlpha(40),
                        child: const Icon(
                          Icons.person_rounded,
                          color: AppColors.white,
                          size: 26,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  // Search bar
                  Container(
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.white.withAlpha(30),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const SizedBox(width: 12),
                        const Icon(Icons.search_rounded,
                            color: AppColors.white, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          'Search doctors, symptoms...',
                          style: AppTypography.bodyMedium.copyWith(
                            color: AppColors.white.withAlpha(180),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          SliverPadding(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 0),
            sliver: SliverToBoxAdapter(
              child: SectionHeader(
                title: 'Quick Actions',
                onSeeAll: () {},
              ),
            ),
          ),

          // Quick action cards
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            sliver: SliverGrid.count(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.4,
              children: [
                _QuickActionCard(
                  icon: Icons.video_call_rounded,
                  label: 'Consult Doctor',
                  color: AppColors.primary,
                  onTap: () => context.push(AppRoutes.videoConsultation),
                ),
                _QuickActionCard(
                  icon: Icons.psychology_rounded,
                  label: 'Symptom Checker',
                  color: AppColors.tertiary,
                  onTap: () => context.push(AppRoutes.aiSymptomChecker),
                ),
                _QuickActionCard(
                  icon: Icons.folder_rounded,
                  label: 'Health Records',
                  color: const Color(0xFF6750A4),
                  onTap: () => context.go(AppRoutes.healthRecords),
                ),
                _QuickActionCard(
                  icon: Icons.medication_rounded,
                  label: 'Medicine Tracker',
                  color: const Color(0xFF006A60),
                  onTap: () => context.push(AppRoutes.medicineTracker),
                ),
              ],
            ),
          ),

          // Emergency banner
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
            sliver: SliverToBoxAdapter(
              child: AppCard(
                padding: const EdgeInsets.all(20),
                color: AppColors.errorContainer,
                onTap: () => context.push(AppRoutes.emergency),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.error.withAlpha(20),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.sos_rounded,
                          color: AppColors.error, size: 28),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Emergency SOS',
                              style: AppTypography.titleSmall
                                  .copyWith(color: AppColors.error)),
                          const SizedBox(height: 2),
                          Text(
                            'Tap to call emergency services',
                            style: AppTypography.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded,
                        color: AppColors.error),
                  ],
                ),
              ),
            ),
          ),

          // Health metrics
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 0),
            sliver: SliverToBoxAdapter(
              child: SectionHeader(
                title: 'Health Overview',
                onSeeAll: () => context.push(AppRoutes.healthMonitoring),
              ),
            ),
          ),

          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            sliver: SliverGrid.count(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.1,
              children: [
                MetricCard(
                  label: 'Blood Pressure',
                  value: '120/80',
                  unit: 'mmHg',
                  icon: Icons.favorite_rounded,
                  iconColor: AppColors.error,
                  trend: 'Normal',
                  trendPositive: true,
                ),
                MetricCard(
                  label: 'Blood Sugar',
                  value: '95',
                  unit: 'mg/dL',
                  icon: Icons.water_drop_rounded,
                  iconColor: AppColors.tertiary,
                  trend: 'Normal',
                  trendPositive: true,
                ),
              ],
            ),
          ),

          // Today's medicines
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 0),
            sliver: SliverToBoxAdapter(
              child: SectionHeader(
                title: "Today's Medicines",
                onSeeAll: () => context.push(AppRoutes.medicineTracker),
              ),
            ),
          ),

          SliverPadding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
            sliver: SliverToBoxAdapter(
              child: AppCard(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withAlpha(20),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.medication_rounded,
                          color: AppColors.primary, size: 24),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Metformin 500mg',
                              style: AppTypography.titleSmall),
                          const SizedBox(height: 2),
                          Text('8:00 AM · 1 tablet',
                              style: AppTypography.bodySmall),
                        ],
                      ),
                    ),
                    ChipTag(
                      label: 'Due',
                      variant: ChipTagVariant.primary,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SwasthyaBottomNav(
        currentIndex: _navIndex,
        onTap: _onNavTap,
      ),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withAlpha(20),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          Text(
            label,
            style: AppTypography.labelMedium.copyWith(
              fontWeight: FontWeight.w600,
            ),
            maxLines: 2,
          ),
        ],
      ),
    );
  }
}
