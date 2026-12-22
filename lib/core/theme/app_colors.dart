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
    required this.accentText,
    required this.chip,
    required this.chipText,
    required this.cardBorder,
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

  /// VA1: accent-coloured text and icons (links, selected labels)
  final Color accentText;

  /// VA1: tinted pill (selected chip, active nav item, badges)
  final Color chip;
  final Color chipText;

  /// VA1: thin border of row cards and grouped lists
  final Color cardBorder;

  // Dark theme. VA1: client dark spec (page #090C0E, surface #171C20, text #F6F8FA)
  static const dark = AppColorScheme(
    background: Color(0xFF090C0E),
    surface: Color(0xFF171C20),
    cardBackground: Color(0xFF171C20),
    textPrimary: Color(0xFFF6F8FA),
    textSecondary: Color(0xFF9AA7B4),
    textOnPrimary: Color(0xFF021320),
    border: Color(0xFF242C33),
    divider: Color(0x14FFFFFF),
    navBackground: Color(0xFF0E1215),
    inputBackground: Color(0xFF171C20),
    skeleton: Color(0xFF242C33),
    accentText: Color(0xFF43CAFF),
    chip: Color(0xFF13262F),
    chipText: Color(0xFF7FD8FF),
    cardBorder: Color(0xFF2A3136),
  );

  // Light theme. VA1: client tokens (ink #081526, muted #51667a, line #d9e6ef,
  // surface #f0f6fa, accent text #006e9e, card border #dcebf4)
  static const light = AppColorScheme(
    background: Color(0xFFF2F8FD),
    surface: Colors.white,
    cardBackground: Colors.white,
    textPrimary: Color(0xFF081526),
    textSecondary: Color(0xFF51667A),
    textOnPrimary: Color(0xFF021320),
    border: Color(0xFFD9E6EF),
    divider: Color(0xFFE3EDF3),
    navBackground: Colors.white,
    inputBackground: Color(0xFFF0F6FA),
    skeleton: Color(0xFFE3EDF3),
    accentText: Color(0xFF006E9E),
    chip: Color(0xFFE8F6FE),
    chipText: Color(0xFF006794),
    cardBorder: Color(0xFFDCEBF4),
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
    Color? accentText,
    Color? chip,
    Color? chipText,
    Color? cardBorder,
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
      accentText: accentText ?? this.accentText,
      chip: chip ?? this.chip,
      chipText: chipText ?? this.chipText,
      cardBorder: cardBorder ?? this.cardBorder,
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
      accentText: Color.lerp(accentText, other.accentText, t)!,
      chip: Color.lerp(chip, other.chip, t)!,
      chipText: Color.lerp(chipText, other.chipText, t)!,
      cardBorder: Color.lerp(cardBorder, other.cardBorder, t)!,
    );
  }

  // Helper to get AppColorScheme from context
  static AppColorScheme of(BuildContext context) {
    return Theme.of(context).extension<AppColorScheme>() ?? light;
  }
}

// Static color constants for use outside of context (e.g., controllers)
class AppColors {
  // Primary & Secondary
  static const Color primary = Color(0xFF00B4F5); // VA1 client primary
  /// VA1: pink-orange gradient for main calls to action
  /// VA1 main call-to-action button (client "primary full": Buy credits, Continue, Message)
  static const LinearGradient ctaGradient = LinearGradient(
    begin: Alignment(-1, -0.35),
    end: Alignment(1, 0.35),
    colors: [Color(0xFFB80D60), Color(0xFFCE2948), Color(0xFFB94308)],
    stops: [0, 0.56, 1],
  );

  /// VA1 accent gradient for small markers and badges (section bar, nav marker, PLAY & WIN badge)
  static const LinearGradient fireGradient = LinearGradient(colors: [Color(0xFFFF882F), Color(0xFFFF2673)]);

  /// VA1 story/status ring (station logo ring when a status is unseen)
  static const LinearGradient ringGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFAC21), Color(0xFFFF6323), Color(0xFFFA207A)],
  );
  static const Color live = Color(0xFFF22659);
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
  static const Color textSecondary = Color(0xFFB0B0B0);
  static const Color textOnDark = Colors.white;
  static const Color textOnPrimary = Colors.white;
  static const Color cardBackground = Color(0xFF121212);
  static const Color navUnselected = Color(0xFFB5B5B5);
}
