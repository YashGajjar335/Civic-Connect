import 'package:flutter/material.dart';

import 'package:civic_connect/res/res_colors.dart';
import 'package:civic_connect/res/res_fonts.dart';

/// Centralized text styles and [ThemeData] matching the Civic Connect prototype.
abstract final class ResTextStyles {
  /// Auth screen headline (`29px`, tight tracking).
  static const TextStyle authTitle = TextStyle(
    fontSize: 29,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.85,
    height: 1.2,
    color: ResColors.ink,
  );

  /// Screen primary heading (`24px`).
  static const TextStyle h1 = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.85,
    height: 1.23,
    color: ResColors.ink,
  );

  /// Section heading (`19px`).
  static const TextStyle h2 = TextStyle(
    fontSize: 19,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.45,
    height: 1.23,
    color: ResColors.ink,
  );

  /// Subsection heading (`15px`).
  static const TextStyle h3 = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.2,
    height: 1.23,
    color: ResColors.ink,
  );

  /// Brand wordmark style (`22px`).
  static const TextStyle brand = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w800,
    letterSpacing: -1.12,
    height: 1.0,
    color: ResColors.brandText,
  );

  /// Body text (`15px`).
  static const TextStyle body = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w400,
    height: 1.42,
    color: ResColors.ink,
  );

  /// Subtitle / supporting paragraph (`14px`, slate).
  static const TextStyle subtitle = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.5,
    color: ResColors.slate,
  );

  /// Caption and metadata (`13px`, slate).
  static const TextStyle caption = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w500,
    height: 1.45,
    color: ResColors.slate,
  );

  /// Form field label (`14px`, semi-bold).
  static const TextStyle fieldLabel = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: ResColors.ink,
  );

  /// Button label (`14px`, semi-bold).
  static const TextStyle button = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.25,
  );
}

/// Application-wide Material 3 theme configured with Civic Connect tokens.
abstract final class AppTheme {
  /// Light theme matching the Civic Connect prototype.
  static ThemeData get light {
    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: ResColors.primary,
      onPrimary: ResColors.white,
      primaryContainer: ResColors.primarySoft,
      onPrimaryContainer: ResColors.primary,
      secondary: ResColors.brandTeal,
      onSecondary: ResColors.white,
      secondaryContainer: ResColors.statusResolvedBg,
      onSecondaryContainer: ResColors.statusResolvedText,
      error: ResColors.statusReportedAccent,
      onError: ResColors.white,
      errorContainer: ResColors.statusReportedBg,
      onErrorContainer: ResColors.statusReportedText,
      surface: ResColors.white,
      onSurface: ResColors.ink,
      surfaceContainerHighest: ResColors.fieldBg,
      onSurfaceVariant: ResColors.slate,
      outline: ResColors.inputBorder,
      outlineVariant: ResColors.line,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: ResColors.white,
      dividerColor: ResColors.line,
      textTheme: const TextTheme(
        headlineMedium: ResTextStyles.authTitle,
        headlineSmall: ResTextStyles.h1,
        titleLarge: ResTextStyles.h2,
        titleMedium: ResTextStyles.h3,
        bodyLarge: ResTextStyles.body,
        bodyMedium: ResTextStyles.subtitle,
        bodySmall: ResTextStyles.caption,
        labelLarge: ResTextStyles.button,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: ResColors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        hintStyle: ResTextStyles.body.copyWith(color: ResColors.placeholder),
        labelStyle: ResTextStyles.fieldLabel,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(ResFonts.radiusInput),
          borderSide: const BorderSide(color: ResColors.inputBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(ResFonts.radiusInput),
          borderSide: const BorderSide(color: ResColors.inputBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(ResFonts.radiusInput),
          borderSide: const BorderSide(color: ResColors.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(ResFonts.radiusInput),
          borderSide: const BorderSide(color: ResColors.statusReportedAccent),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(ResFonts.radiusInput),
          borderSide: const BorderSide(
            color: ResColors.statusReportedAccent,
            width: 1.5,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: ResColors.toastBg,
        contentTextStyle: ResTextStyles.subtitle.copyWith(
          color: ResColors.white,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ResFonts.radiusCard),
        ),
      ),
    );
  }
}
