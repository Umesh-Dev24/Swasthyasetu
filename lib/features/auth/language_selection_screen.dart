import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/gradient_button.dart';
import '../../core/widgets/language_option_tile.dart';

class LanguageSelectionScreen extends StatefulWidget {
  const LanguageSelectionScreen({super.key});

  @override
  State<LanguageSelectionScreen> createState() =>
      _LanguageSelectionScreenState();
}

class _LanguageSelectionScreenState extends State<LanguageSelectionScreen> {
  int _selectedIndex = 0;

  static const _languages = [
    (flag: '🇮🇳', name: 'English', subtitle: 'English'),
    (flag: '🇮🇳', name: 'हिंदी', subtitle: 'Hindi'),
    (flag: '🇮🇳', name: 'తెలుగు', subtitle: 'Telugu'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 40),
              Text('Choose Your\nLanguage', style: AppTypography.headlineMedium),
              const SizedBox(height: 8),
              Text(
                'Select your preferred language to continue',
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.secondary,
                ),
              ),
              const SizedBox(height: 40),
              ...List.generate(
                _languages.length,
                (i) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: LanguageOptionTile(
                    flag: _languages[i].flag,
                    languageName: _languages[i].name,
                    subtitle: _languages[i].subtitle,
                    isSelected: _selectedIndex == i,
                    onTap: () => setState(() => _selectedIndex = i),
                  ),
                ),
              ),
              const Spacer(),
              GradientButton(
                label: 'Continue',
                onPressed: () => context.go(AppRoutes.welcome),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}
