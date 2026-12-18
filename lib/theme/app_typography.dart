import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Type scale tuned for older users: nothing below 16 px, form input 18 px.
abstract final class AppTypography {
  /// Rounded geometric sans used for all text in the app.
  static const String fontFamily = 'Outfit';

  /// [base] restyled as the "HotelFlow" wordmark: lighter and tighter than
  /// ordinary headings, like a logo.
  static TextStyle brand(TextStyle? base) =>
      (base ?? const TextStyle()).copyWith(
        fontFamily: fontFamily,
        fontWeight: FontWeight.w500,
        letterSpacing: -0.5,
      );

  /// Tiny print for things nobody needs to read while working, such as the
  /// version number. The only style below the 16 px minimum: never use it
  /// for labels, data or anything the user acts on.
  static const TextStyle fineprint = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.3,
  );

  static const TextTheme textTheme = TextTheme(
    displaySmall: TextStyle(
      fontSize: 34,
      fontWeight: FontWeight.w700,
      color: AppColors.textPrimary,
      height: 1.2,
    ),
    headlineMedium: TextStyle(
      fontSize: 28,
      fontWeight: FontWeight.w600,
      color: AppColors.textPrimary,
      height: 1.25,
    ),
    headlineSmall: TextStyle(
      fontSize: 24,
      fontWeight: FontWeight.w600,
      color: AppColors.textPrimary,
      height: 1.3,
    ),
    titleLarge: TextStyle(
      fontSize: 22,
      fontWeight: FontWeight.w600,
      color: AppColors.textPrimary,
      height: 1.3,
    ),
    titleMedium: TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w600,
      color: AppColors.textPrimary,
      height: 1.35,
    ),
    titleSmall: TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w600,
      color: AppColors.textPrimary,
      height: 1.4,
    ),
    bodyLarge: TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w400,
      color: AppColors.textPrimary,
      height: 1.45,
    ),
    bodyMedium: TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w400,
      color: AppColors.textPrimary,
      height: 1.5,
    ),
    bodySmall: TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w400,
      color: AppColors.textSecondary,
      height: 1.45,
    ),
    labelLarge: TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w600,
      height: 1.3,
    ),
    labelMedium: TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w500,
      height: 1.3,
    ),
    labelSmall: TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w600,
      letterSpacing: 1.2,
      color: AppColors.textSecondary,
      height: 1.3,
    ),
  );

  /// Big number or word on a stat tile ("2", "Wolny").
  static const TextStyle statValue = TextStyle(
    fontFamily: fontFamily,
    fontSize: 32,
    fontWeight: FontWeight.w700,
    height: 1.15,
  );

  /// Small caption above a stat value ("Pojemność").
  static const TextStyle statLabel = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.3,
  );
}
