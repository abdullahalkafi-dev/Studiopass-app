import 'package:flutter/material.dart';

// ThemeExtension for context-aware colors
@immutable
class AppColorScheme extends ThemeExtension<AppColorScheme> {
  const AppColorScheme({
    required this.background,
    required this.surface,
    required this.cardBackground,
    required this.textPrimary,
    required this.textSecondary,
    required this.textOnPrimary,
    required this.border,
    required this.divider,
    required this.navBackground,
    required this.inputBackground,
    required this.skeleton,
  });

  final Color background;
  final Color surface;
  final Color cardBackground;
  final Color textPrimary;
  final Color textSecondary;
  final Color textOnPrimary;
  final Color border;
  final Color divider;
  final Color navBackground;
  final Color inputBackground;
  final Color skeleton;

  // Dark theme (current)
  static const dark = AppColorScheme(
    background: Color(0xFF0D0D0D),
    surface: Color(0xFF181818),
    cardBackground: Color(0xFF121212),
    textPrimary: Color(0xFFF3F3F3),
    textSecondary: Color(0xFFB0B0B0),
    textOnPrimary: Colors.white,
    border: Color(0xFF2A2D3E),
    divider: Color(0x1AFFFFFF),
    navBackground: Color(0xFF0D0D0D),
    inputBackground: Color(0xFF1A1D2E),
    skeleton: Color(0xFF2A2D3E),
  );

  // Light theme
  static const light = AppColorScheme(
    background: Color(0xFFF5F5F5),
    surface: Colors.white,
    cardBackground: Colors.white,
    textPrimary: Color(0xFF1A1A1A),
    textSecondary: Color(0xFF6B6B6B),
    textOnPrimary: Colors.white,
    border: Color(0xFFE0E0E0),
    divider: Color(0x1A000000),
    navBackground: Colors.white,
    inputBackground: Color(0xFFF0F0F0),
    skeleton: Color(0xFFE0E0E0),
  );

  @override
  AppColorScheme copyWith({
    Color? background,
    Color? surface,
    Color? cardBackground,
    Color? textPrimary,
    Color? textSecondary,
    Color? textOnPrimary,
    Color? border,
    Color? divider,
    Color? navBackground,
    Color? inputBackground,
    Color? skeleton,
  }) {
    return AppColorScheme(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      cardBackground: cardBackground ?? this.cardBackground,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textOnPrimary: textOnPrimary ?? this.textOnPrimary,
      border: border ?? this.border,
      divider: divider ?? this.divider,
      navBackground: navBackground ?? this.navBackground,
      inputBackground: inputBackground ?? this.inputBackground,
      skeleton: skeleton ?? this.skeleton,
    );
  }

  @override
  AppColorScheme lerp(AppColorScheme? other, double t) {
    if (other is! AppColorScheme) return this;
    return AppColorScheme(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      cardBackground: Color.lerp(cardBackground, other.cardBackground, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textOnPrimary: Color.lerp(textOnPrimary, other.textOnPrimary, t)!,
      border: Color.lerp(border, other.border, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      navBackground: Color.lerp(navBackground, other.navBackground, t)!,
      inputBackground: Color.lerp(inputBackground, other.inputBackground, t)!,
      skeleton: Color.lerp(skeleton, other.skeleton, t)!,
    );
  }

  // Helper to get AppColorScheme from context
  static AppColorScheme of(BuildContext context) {
    return Theme.of(context).extension<AppColorScheme>() ?? dark;
  }
}

// Static color constants for use outside of context (e.g., controllers)
class AppColors {
  // Primary & Secondary
  static const Color primary = Color(0xFF00B2FF);
  static const Color secondary = Color(0xFF2A2D3E);
  static const Color accent = Color(0xFF15E400);

  // Status Colors
  static const Color success = Color(0xFF4CAF50);
  static const Color error = Color(0xFFF44336);
  static const Color warning = Color(0xFFFF9800);
  static const Color info = Color(0xFF2196F3);

  // Brand Colors (theme-independent)
  static const Color navSelectedBg = Color(0xFF0D1F2D);
  static const Color searchBackground = Color(0xFF43B7F1);
  static const Color unselectedTab = Color(0xFF717171);

  // Greyscale
  static const Color grey100 = Color(0xFFF5F5F5);
  static const Color grey200 = Color(0xFFEEEEEE);
  static const Color grey300 = Color(0xFFE0E0E0);
  static const Color grey400 = Color(0xFFBDBDBD);
  static const Color grey500 = Color(0xFF9E9E9E);

  // Legacy aliases (for gradual migration)
  static const Color background = Color(0xFF0D0D0D);
  static const Color darkBackground = Color(0xFF1A1C29);
  static const Color surface = Color(0xFF181818);
  static const Color darkSurface = Color(0xFF242731);
  static const Color textPrimary = Color(0xFFF3F3F3);
  static const Color textSecondary = Color(0xFFF3F3F3);
  static const Color textOnDark = Colors.white;
  static const Color textOnPrimary = Colors.white;
  static const Color cardBackground = Color(0xFF121212);
  static const Color navUnselected = Color(0xFFB5B5B5);
}
