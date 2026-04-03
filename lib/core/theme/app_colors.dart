import 'package:flutter/material.dart';

/// All color tokens for SwasthyaSetu design system.
/// Light mode is the primary theme. Dark splash tokens are used only on SplashScreen.
abstract final class AppColors {
  // ── Primary ──────────────────────────────────────────────────────────────
  static const Color primary = Color(0xFFFF6A3D);
  static const Color primaryGradientEnd = Color(0xFFFFA66B);
  static const Color primaryContainer = Color(0xFFFFDBD1);
  static const Color primaryFixedDim = Color(0xFFFFB59F);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color onPrimaryContainer = Color(0xFF611600);

  // ── Secondary ─────────────────────────────────────────────────────────────
  static const Color secondary = Color(0xFF5E5E5E);
  static const Color secondaryContainer = Color(0xFFE4E2E2);
  static const Color onSecondary = Color(0xFFFFFFFF);
  static const Color onSecondaryContainer = Color(0xFF1B1C1C);

  // ── Tertiary (teal accent) ────────────────────────────────────────────────
  static const Color tertiary = Color(0xFF006875);
  static const Color tertiaryContainer = Color(0xFF00A9BC);
  static const Color onTertiary = Color(0xFFFFFFFF);
  static const Color onTertiaryContainer = Color(0xFF001F24);

  // ── Error ─────────────────────────────────────────────────────────────────
  static const Color error = Color(0xFFBA1A1A);
  static const Color errorContainer = Color(0xFFFFDAD6);
  static const Color onError = Color(0xFFFFFFFF);
  static const Color onErrorContainer = Color(0xFF410002);

  // ── Surfaces (Light) ──────────────────────────────────────────────────────
  static const Color background = Color(0xFFF8F9FB);
  static const Color surface = Color(0xFFF8F9FB);
  static const Color surfaceDim = Color(0xFFD9DADC);
  static const Color surfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color surfaceContainerLow = Color(0xFFF2F3F5);
  static const Color surfaceContainer = Color(0xFFEDEEF0);
  static const Color surfaceContainerHigh = Color(0xFFE7E8EA);
  static const Color surfaceContainerHighest = Color(0xFFE1E2E4);
  static const Color inverseSurface = Color(0xFF2E3132);
  static const Color inverseOnSurface = Color(0xFFEFF1F2);

  // ── Text / On-surface ─────────────────────────────────────────────────────
  static const Color onSurface = Color(0xFF191C1E);
  static const Color onSurfaceVariant = Color(0xFF3F4849);
  static const Color outline = Color(0xFF8D7169);
  static const Color outlineVariant = Color(0xFFE1BFB6);

  // ── Splash / Dark tokens (used only on SplashScreen) ─────────────────────
  static const Color splashBackground = Color(0xFF111415);
  static const Color splashSurfaceContainerLow = Color(0xFF191C1E);
  static const Color splashSurfaceContainer = Color(0xFF1D2022);
  static const Color splashSurfaceBright = Color(0xFF37393B);
  static const Color splashLoadingTrack = Color(0x26FFFFFF); // rgba(255,255,255,0.15)

  // ── Semantic shortcuts ────────────────────────────────────────────────────
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);
  static const Color transparent = Color(0x00000000);

  // ── ColorScheme factory ───────────────────────────────────────────────────
  static ColorScheme lightColorScheme() => const ColorScheme(
        brightness: Brightness.light,
        primary: primary,
        onPrimary: onPrimary,
        primaryContainer: primaryContainer,
        onPrimaryContainer: onPrimaryContainer,
        secondary: secondary,
        onSecondary: onSecondary,
        secondaryContainer: secondaryContainer,
        onSecondaryContainer: onSecondaryContainer,
        tertiary: tertiary,
        onTertiary: onTertiary,
        tertiaryContainer: tertiaryContainer,
        onTertiaryContainer: onTertiaryContainer,
        error: error,
        onError: onError,
        errorContainer: errorContainer,
        onErrorContainer: onErrorContainer,
        surface: surface,
        onSurface: onSurface,
        onSurfaceVariant: onSurfaceVariant,
        outline: outline,
        outlineVariant: outlineVariant,
        inverseSurface: inverseSurface,
        onInverseSurface: inverseOnSurface,
        inversePrimary: primaryFixedDim,
        surfaceContainerLowest: surfaceContainerLowest,
        surfaceContainerLow: surfaceContainerLow,
        surfaceContainer: surfaceContainer,
        surfaceContainerHigh: surfaceContainerHigh,
        surfaceContainerHighest: surfaceContainerHighest,
      );
}
