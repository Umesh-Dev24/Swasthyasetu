import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/gradient_button.dart';

class OnboardingScreen3 extends StatelessWidget {
  const OnboardingScreen3({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const Spacer(flex: 2),
              Container(
                width: 240,
                height: 240,
                decoration: BoxDecoration(
                  color: AppColors.secondaryContainer,
                  borderRadius: BorderRadius.circular(40),
                ),
                child: const Icon(
                  Icons.people_rounded,
                  size: 100,
                  color: AppColors.secondary,
                ),
              ),
              const Spacer(),
              Text(
                'Healthcare for\nEvery Village',
                textAlign: TextAlign.center,
                style: AppTypography.headlineMedium,
              ),
              const SizedBox(height: 16),
              Text(
                'Bridging the gap between rural communities and quality healthcare across India.',
                textAlign: TextAlign.center,
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.secondary,
                  height: 1.6,
                ),
              ),
              const Spacer(flex: 2),
              GradientButton(
                label: 'Get Started',
                onPressed: () => context.go(AppRoutes.language),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
