import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_gradients.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/bottom_nav_bar.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Container(
              padding: const EdgeInsets.fromLTRB(24, 56, 24, 32),
              decoration: const BoxDecoration(
                gradient: AppGradients.hero,
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 36,
                    backgroundColor: AppColors.white.withAlpha(40),
                    child: const Icon(Icons.person_rounded,
                        size: 40, color: AppColors.white),
                  ),
                  const SizedBox(width: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Umesh Chandranayak',
                          style: AppTypography.titleMedium
                              .copyWith(color: AppColors.white)),
                      const SizedBox(height: 4),
                      Text('+91 98765 43210',
                          style: AppTypography.bodySmall
                              .copyWith(color: AppColors.white.withAlpha(200))),
                    ],
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(24),
            sliver: SliverToBoxAdapter(
              child: Column(
                children: [
                  _ProfileSection(title: 'Account', items: [
                    _ProfileTile(
                        icon: Icons.person_outline_rounded, label: 'Personal Info'),
                    _ProfileTile(
                        icon: Icons.medical_information_outlined,
                        label: 'Medical Info'),
                    _ProfileTile(
                        icon: Icons.contact_emergency_outlined,
                        label: 'Emergency Contacts'),
                  ]),
                  const SizedBox(height: 20),
                  _ProfileSection(title: 'Preferences', items: [
                    _ProfileTile(
                        icon: Icons.language_rounded,
                        label: 'Language',
                        trailing: 'English',
                        onTap: () => context.go(AppRoutes.language)),
                    _ProfileTile(
                        icon: Icons.notifications_outlined,
                        label: 'Notifications'),
                    _ProfileTile(
                        icon: Icons.privacy_tip_outlined, label: 'Privacy'),
                  ]),
                  const SizedBox(height: 20),
                  _ProfileSection(title: 'Support', items: [
                    _ProfileTile(
                        icon: Icons.help_outline_rounded, label: 'Help & FAQ'),
                    _ProfileTile(
                        icon: Icons.info_outline_rounded, label: 'About'),
                    _ProfileTile(
                        icon: Icons.logout_rounded,
                        label: 'Sign Out',
                        textColor: AppColors.error),
                  ]),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SwasthyaBottomNav(
        currentIndex: 3,
        onTap: (i) {
          if (i == 0) context.go(AppRoutes.home);
          if (i == 1) context.go(AppRoutes.aiChatbot);
          if (i == 2) context.go(AppRoutes.healthRecords);
        },
      ),
    );
  }
}

class _ProfileSection extends StatelessWidget {
  const _ProfileSection({required this.title, required this.items});
  final String title;
  final List<Widget> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 12),
          child: Text(title,
              style: AppTypography.labelMedium.copyWith(
                color: AppColors.secondary,
                letterSpacing: 1,
              )),
        ),
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(children: items),
        ),
      ],
    );
  }
}

class _ProfileTile extends StatelessWidget {
  const _ProfileTile({
    required this.icon,
    required this.label,
    this.trailing,
    this.textColor,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String? trailing;
  final Color? textColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon,
          color: textColor ?? AppColors.onSurfaceVariant, size: 22),
      title: Text(label,
          style: AppTypography.bodyMedium.copyWith(color: textColor)),
      trailing: trailing != null
          ? Text(trailing!,
              style: AppTypography.labelSmall.copyWith(color: AppColors.primary))
          : const Icon(Icons.chevron_right_rounded,
              color: AppColors.outlineVariant, size: 20),
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
    );
  }
}
