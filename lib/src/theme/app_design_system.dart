import 'package:flutter/material.dart';

class AppDesignSystem {
  AppDesignSystem._();

  static const String fontFamily = 'Manrope';
  static const Color primary = Color(0xFFF39A17);
  static const Color secondary = Color(0xFF242B4B);
  static const Color neutral = Color(0xFF12182B);
  static const Color background = Color(0xFF20284B);
  static const Color surface = Color(0xFF151A2E);
  static const Color surfaceMuted = Color(0xFF232A4A);
  static const Color borderSoft = Color(0xFF30375D);
  static const Color textMuted = Color(0xFFB9BED7);
  static const Color textSoft = Color(0xFFC9CCE3);
  static const Color scaffoldDark = Color(0xFF091017);
  static const Color cardDark = Color(0xFF101524);
  static const Color inputFill = Color(0xFF1C2340);
  static const Color loginSurface = Color(0xFF11162A);
  static const Color loginBorder = Color(0xFF2B3254);
  static const Color dangerSurface = Color(0xFF2A1A21);
  static const Color dangerBorder = Color(0xFF6A3340);
  static const Color overlayStrong = Color(0xAA13192D);
  static const Color overlayMedium = Color(0x88131A2D);
  static const Color shadowSoft = Color(0x44000000);
  static const Color shadowLight = Color(0x33000000);
  static const Color shadowSubtle = Color(0x22000000);
  static const Color dotOverlay = Color(0x44FFFFFF);

  static final ColorScheme _lightColorScheme = ColorScheme.fromSeed(
    seedColor: primary,
    brightness: Brightness.light,
  ).copyWith(
    secondary: secondary,
    primary: primary,
    surface: surface,
    onSurface: Colors.white,
    onSurfaceVariant: textSoft,
    error: AppStatusColors.error,
  );

  static final ColorScheme _darkColorScheme = ColorScheme.fromSeed(
    seedColor: primary,
    brightness: Brightness.dark,
  ).copyWith(
    primary: const Color(0xFFFF8A50),
    secondary: const Color(0xFF66D9E8),
    surface: const Color(0xFF11161C),
    error: const Color(0xFFFF6B6B),
  );

  static ThemeData theme([Brightness brightness = Brightness.light]) {
    final isDark = brightness == Brightness.dark;
    final scheme = isDark ? _darkColorScheme : _lightColorScheme;
    return ThemeData(
      colorScheme: scheme,
      scaffoldBackgroundColor: isDark ? scaffoldDark : background,
      useMaterial3: true,
      fontFamily: fontFamily,
      textTheme: (isDark
              ? Typography.material2021().white
              : Typography.material2021().black)
          .apply(fontFamily: fontFamily),
      cardTheme: CardThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(26),
        ),
        elevation: 0,
        surfaceTintColor: scheme.surface,
        color: isDark ? cardDark : surface,
        shadowColor: isDark ? Colors.black54 : shadowSoft,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: neutral,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          padding: const EdgeInsets.symmetric(
            vertical: AppSpacing.small,
            horizontal: AppSpacing.large,
          ),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? const Color(0xFF11161C) : inputFill,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: const BorderSide(color: borderSoft),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: const BorderSide(color: borderSoft),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: const BorderSide(color: primary, width: 1.4),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.white,
        centerTitle: false,
      ),
    );
  }

  static Color get chipBackground => Color.lerp(neutral, Colors.white, 0.92)!;
}

class AppSpacing {
  AppSpacing._();

  static const double small = 8;
  static const double medium = 16;
  static const double large = 24;
}

class AppStatusColors {
  AppStatusColors._();

  static const Color success = Color(0xFF0F9D58);
  static const Color warning = Color(0xFFF9A825);
  static const Color info = Color(0xFF1D9BF0);
  static const Color error = Color(0xFFB00020);
  static const Color accent = Color(0xFFEA7800);
  static const Color neutral = Color(0xFF4B5563);
}

enum StatusCategory { liveMusic, outdoor, open, closed, environment, info, neutral }

class StatusChipStyle {
  StatusChipStyle._();

  static Color color(StatusCategory category) {
    switch (category) {
      case StatusCategory.liveMusic:
        return AppStatusColors.info;
      case StatusCategory.outdoor:
        return AppStatusColors.success;
      case StatusCategory.open:
        return AppStatusColors.success;
      case StatusCategory.closed:
        return AppStatusColors.error;
      case StatusCategory.environment:
        return AppStatusColors.accent;
      case StatusCategory.info:
        return AppStatusColors.info;
      case StatusCategory.neutral:
        return AppStatusColors.neutral;
    }
  }

  static Color textColor(StatusCategory category) => color(category);

  static Color background(StatusCategory category) {
    return Color.lerp(color(category), Colors.white, 0.85)!;
  }
}

class StatusChipWidget extends StatelessWidget {
  final String label;
  final StatusCategory category;
  final IconData? icon;

  const StatusChipWidget({
    super.key,
    required this.label,
    required this.category,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final color = StatusChipStyle.textColor(category);
    return Chip(
      backgroundColor: StatusChipStyle.background(category),
      avatar: icon == null ? null : Icon(icon, size: 18, color: color),
      label: Text(
        label,
        style: TextStyle(color: color),
      ),
    );
  }
}
 
