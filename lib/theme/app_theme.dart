import 'package:flutter/material.dart';

/// Spacing scale strictly based on 4px rhythm.
class AppSpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;
}

/// Consistent corner radii across surfaces, controls, and pills.
class AppRadius {
  static const double control = 12;
  static const double card = 16;
  static const double sheet = 20;
  static const double pill = 999;
}

/// Vibrant Royal Sapphire & Cool Periwinkle Color Architecture (WCAG AA/AAA).
class AppColors {
  // 60% Soft Tinted Canvas & Crisp Surfaces (Periwinkle Mist + Pure White Cards)
  static const Color bg = Color(0xFFEEF2FF); // Soft Periwinkle Mist
  static const Color surface = Color(0xFFFFFFFF); // Crisp Pure White
  static const Color secondaryFill = Color(0xFFE4EBFF); // Ice Blue Input Fill
  static const Color surfaceSubtle = Color(0xFFF6F8FF);

  // Precision Cool-Blue Hairline Borders (1px tactile flat elevation)
  static const Color border = Color(0xFFD5DFFA);
  static const Color borderSoft = Color(0xFFE2E9FC);
  static const Color borderStrong = Color(0xFFB8C8F2);

  // 30% Deep Midnight Indigo Ink & Structural Anchor
  static const Color ink = Color(0xFF111A3A); // Deep Midnight Indigo
  static const Color inkSecondary = Color(0xFF48567A); // Cool Indigo-Slate
  static const Color inkMuted = Color(0xFF8391B4); // Periwinkle Muted

  // 10% Primary Brand & Vibrant Reference Accents
  static const Color primary = Color(0xFF172CB3); // Royal Sapphire
  static const Color primaryPressed = Color(0xFF0F1F8A); // Deep Royal Cobalt
  static const Color primarySoft = Color(0xFFE8EEFF);
  static const Color primaryTint = Color(0xFFD4E0FF);
  static const Color primaryBorder = Color(0xFFB4C6FA);

  static const Color accentSky = Color(0xFF2EA8E6); // Vibrant Sky Cyan
  static const Color accentSkyDark = Color(0xFF0284C7);
  static const Color accentGreen = Color(0xFF1E9E47); // Fresh Leaf Green
  static const Color accentGreenDark = Color(0xFF15803D);
  static const Color accentAmber = Color(0xFFF59E0B); // Warm Marigold

  // Semantic Status Tokens (Harmonized & WCAG AA/AAA Scannable)
  static const Color pendingBg = Color(0xFFFFF4D6);
  static const Color pendingBorder = Color(0xFFFBC658);
  static const Color pendingText = Color(0xFF92400E);

  static const Color progressBg = Color(0xFFE0F2FE);
  static const Color progressBorder = Color(0xFF60C5F1);
  static const Color progressText = Color(0xFF075985);

  static const Color resolvedBg = Color(0xFFDCFCE7);
  static const Color resolvedBorder = Color(0xFF5BD481);
  static const Color resolvedText = Color(0xFF14532D);

  static const Color rejectedBg = Color(0xFFFFE4E8);
  static const Color rejectedBorder = Color(0xFFFB8DA0);
  static const Color rejectedText = Color(0xFF9F1239);

  // Backward-compatible semantic aliases
  static const Color bgWarm = secondaryFill;
  static const Color inkPlaceholder = inkMuted;
  static const Color obsidian = ink;
  static const Color navy = ink;
  static const Color teal = primary;
  static const Color tealDark = primaryPressed;
  static const Color tealSoft = primarySoft;
  static const Color amberBg = pendingBg;
  static const Color amberBorder = pendingBorder;
  static const Color amberText = pendingText;
  static const Color emeraldBg = resolvedBg;
  static const Color emeraldBorder = resolvedBorder;
  static const Color emeraldText = resolvedText;
  static const Color roseBg = rejectedBg;
  static const Color roseBorder = rejectedBorder;
  static const Color roseText = rejectedText;
}

class AppMotion {
  static const Duration fast = Duration(milliseconds: 110);
  static const Duration medium = Duration(milliseconds: 220);
  static const Duration standard = Duration(milliseconds: 280);
  static const Duration staggerStep = Duration(milliseconds: 40);
  static const Curve easeOut = Curves.easeOutCubic;
  static const Curve smooth = Curves.fastOutSlowIn;
}

class AppTypography {
  static const TextStyle display = TextStyle(
    fontSize: 26,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
    letterSpacing: -0.5,
    height: 1.2,
  );

  static const TextStyle pageTitle = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
    letterSpacing: -0.45,
    height: 1.25,
  );

  static const TextStyle sectionTitle = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: AppColors.ink,
    letterSpacing: -0.25,
    height: 1.3,
  );

  static const TextStyle cardTitle = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    color: AppColors.ink,
    letterSpacing: -0.2,
    height: 1.35,
  );

  static const TextStyle body = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: AppColors.inkSecondary,
    height: 1.5,
  );

  static const TextStyle caption = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: AppColors.inkSecondary,
    height: 1.35,
  );

  static const TextStyle mono = TextStyle(
    fontFamily: 'monospace',
    fontFeatures: [FontFeature.tabularFigures()],
    letterSpacing: 0.25,
  );

  static const TextStyle tabular = TextStyle(
    fontFeatures: [FontFeature.tabularFigures()],
  );
}

class AppTheme {
  static ThemeData light() {
    const colorScheme = ColorScheme.light(
      primary: AppColors.primary,
      onPrimary: Colors.white,
      primaryContainer: AppColors.primarySoft,
      onPrimaryContainer: AppColors.primaryPressed,
      secondary: AppColors.ink,
      onSecondary: Colors.white,
      surface: AppColors.surface,
      onSurface: AppColors.ink,
      surfaceContainerHighest: AppColors.secondaryFill,
      error: AppColors.rejectedText,
      onError: Colors.white,
      errorContainer: AppColors.rejectedBg,
      onErrorContainer: AppColors.rejectedText,
      outline: AppColors.border,
      outlineVariant: AppColors.borderSoft,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.bg,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.35,
        ),
        iconTheme: IconThemeData(color: Colors.white, size: 22),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: const BorderSide(color: AppColors.border, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.secondaryFill,
        hintStyle: const TextStyle(
          fontSize: 14,
          color: AppColors.inkMuted,
          fontWeight: FontWeight.w400,
        ),
        labelStyle: const TextStyle(
          fontSize: 13.5,
          color: AppColors.inkSecondary,
          fontWeight: FontWeight.w500,
        ),
        floatingLabelStyle: const TextStyle(
          fontSize: 13,
          color: AppColors.primary,
          fontWeight: FontWeight.w600,
        ),
        errorStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: AppColors.rejectedText,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.control),
          borderSide: const BorderSide(color: AppColors.border, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.control),
          borderSide: const BorderSide(color: AppColors.border, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.control),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.control),
          borderSide: const BorderSide(color: AppColors.rejectedText, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.control),
          borderSide: const BorderSide(
            color: AppColors.rejectedText,
            width: 1.5,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.borderStrong,
          disabledForegroundColor: AppColors.surface,
          elevation: 0,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.control),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.1,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.ink,
          backgroundColor: AppColors.surface,
          side: const BorderSide(color: AppColors.border, width: 1),
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.control),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.1,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          textStyle: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.ink,
        contentTextStyle: const TextStyle(
          color: Colors.white,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.control),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.border,
        thickness: 1,
        space: 1,
      ),
    );
  }

  static const TextStyle monoStyle = AppTypography.mono;
  static const TextStyle tabularNumber = AppTypography.tabular;
}
