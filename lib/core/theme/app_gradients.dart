import 'package:flutter/material.dart';
import 'app_colors.dart';

/// Gradient definitions for SwasthyaSetu.
abstract final class AppGradients {
  /// Primary CTA gradient — used on buttons, hero banners.
  static const LinearGradient primary = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    stops: [0.0, 1.0],
    colors: [AppColors.primary, AppColors.primaryGradientEnd],
  );

  /// Hero section gradient — slightly deeper orange.
  static const LinearGradient hero = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    stops: [0.0, 1.0],
    colors: [Color(0xFFFF5722), Color(0xFFFF8A65)],
  );

  /// Splash screen gradient — three-stop warm orange.
  static const LinearGradient splash = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    stops: [0.0, 0.5, 1.0],
    colors: [
      AppColors.primary,
      Color(0xFFFF8A50),
      AppColors.primaryGradientEnd,
    ],
  );

  /// Subtle surface tint gradient for card headers.
  static const LinearGradient surfaceTint = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFF3EF), Color(0xFFFFF8F5)],
  );
}
