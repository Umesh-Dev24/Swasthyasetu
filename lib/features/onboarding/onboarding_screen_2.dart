import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/gradient_button.dart';

class OnboardingScreen2 extends StatelessWidget {
  const OnboardingScreen2({super.key});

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
                  color: AppColors.tertiary.withAlpha(20),
                  borderRadius: BorderRadius.circular(40),
                ),
                child: const Icon(
                  Icons.psychology_rounded,
                  size: 100,
                  color: AppColors.tertiary,
                ),
              ),
              const Spacer(),
              Text(
                'AI-Powered\nDiagnosis',
                textAlign: TextAlign.center,
                style: AppTypography.headlineMedium,
              ),
              const SizedBox(height: 16),
              Text(
                'Our intelligent symptom checker and AI chatbot guide you to the right care instantly.',
                textAlign: TextAlign.center,
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.secondary,
                  height: 1.6,
                ),
              ),
              const Spacer(flex: 2),
              GradientButton(
                label: 'Next',
                onPressed: () => context.go(AppRoutes.onboarding3),
              ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: () => context.go(AppRoutes.language),
                child: Text(
                  'Skip',
                  style: AppTypography.labelMedium.copyWith(
                    color: AppColors.secondary,
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
