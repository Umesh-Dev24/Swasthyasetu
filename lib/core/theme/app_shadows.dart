import 'package:flutter/material.dart';

/// Shadow definitions for SwasthyaSetu design system.
/// Based on: 0px 8px 24px rgba(25, 28, 30, 0.04) ambient style.
abstract final class AppShadows {
  /// Soft ambient shadow — used on standard cards and containers.
  static const List<BoxShadow> ambient = [
    BoxShadow(
      color: Color(0x0D000000), // rgba(0,0,0,0.05)
      blurRadius: 20,
      offset: Offset(0, 4),
      spreadRadius: -2,
    ),
    BoxShadow(
      color: Color(0x08000000), // rgba(0,0,0,0.03)
      blurRadius: 12,
      offset: Offset(0, 2),
      spreadRadius: -2,
    ),
  ];

  /// Premium card shadow — used on elevated feature cards.
  static const List<BoxShadow> card = [
    BoxShadow(
      color: Color(0x14000000), // rgba(0,0,0,0.08)
      blurRadius: 40,
      offset: Offset(0, 20),
      spreadRadius: -12,
    ),
  ];

  /// Focus ring shadow — used on focused input fields (orange tint).
  static const List<BoxShadow> focus = [
    BoxShadow(
      color: Color(0x1AFF6A3D), // rgba(255,106,61,0.10)
      blurRadius: 0,
      spreadRadius: 4,
    ),
  ];

  /// Floating action shadow — used on FABs and SOS button.
  static const List<BoxShadow> floating = [
    BoxShadow(
      color: Color(0x29000000), // rgba(0,0,0,0.16)
      blurRadius: 24,
      offset: Offset(0, 8),
      spreadRadius: -4,
    ),
  ];
}
