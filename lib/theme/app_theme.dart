import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_radius.dart';
import 'app_spacing.dart';
import 'app_typography.dart';

export 'app_colors.dart';
export 'app_motion.dart';
export 'app_radius.dart';
export 'app_shadows.dart';
export 'app_spacing.dart';
export 'app_typography.dart';

/// Extra button styles that don't map onto a Material button type.
abstract final class AppButtonStyles {
  /// Destructive action (delete reservation, delete guest).
  static final ButtonStyle danger = ElevatedButton.styleFrom(
    backgroundColor: AppColors.danger,
    foregroundColor: AppColors.onDanger,
  );

  /// Text-only destructive action (e.g. "Usuń" next to "Zamknij" in a dialog).
  static final ButtonStyle dangerText = TextButton.styleFrom(
    foregroundColor: AppColors.danger,
  );
}

abstract final class AppTheme {
  static const Size _buttonMinSize = Size(64, AppSpacing.minTapTarget);
  static const EdgeInsets _buttonPadding = EdgeInsets.symmetric(
    horizontal: AppSpacing.lg + 4,
    vertical: 12,
  );

  /// Pill-shaped buttons, as in the inspiration designs.
  static const OutlinedBorder _buttonShape = StadiumBorder();

  static ThemeData get light {
    final colorScheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          brightness: Brightness.light,
        ).copyWith(
          primary: AppColors.primary,
          onPrimary: AppColors.onPrimary,
          primaryContainer: AppColors.primaryContainer,
          onPrimaryContainer: AppColors.onPrimaryContainer,
          secondary: AppColors.accent,
          onSecondary: AppColors.onPrimary,
          secondaryContainer: AppColors.primaryContainer,
          onSecondaryContainer: AppColors.onPrimaryContainer,
          surface: AppColors.surface,
          onSurface: AppColors.textPrimary,
          onSurfaceVariant: AppColors.textSecondary,
          surfaceContainerLowest: AppColors.surface,
          surfaceContainerLow: AppColors.surfaceMuted,
          surfaceContainer: AppColors.background,
          surfaceContainerHigh: AppColors.background,
          surfaceContainerHighest: AppColors.border,
          outline: AppColors.textSecondary,
          outlineVariant: AppColors.border,
          error: AppColors.danger,
          onError: AppColors.onDanger,
          errorContainer: AppColors.dangerContainer,
          scrim: AppColors.scrim,
        );

    const textTheme = AppTypography.textTheme;

    return ThemeData(
      useMaterial3: true,
      fontFamily: AppTypography.fontFamily,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.background,
      canvasColor: AppColors.background,
      textTheme: textTheme,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      // No click "ripple" circle anywhere in the app (buttons, lists, tiles,
      // tabs, calendar). Hover colours stay, so it's still clear what is
      // under the mouse.
      splashFactory: NoSplash.splashFactory,
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        toolbarHeight: 72,
        titleSpacing: AppSpacing.lg,
        titleTextStyle: textTheme.headlineMedium?.copyWith(
          fontFamily: AppTypography.fontFamily,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          disabledBackgroundColor: AppColors.border,
          disabledForegroundColor: AppColors.textSecondary,
          elevation: 0,
          minimumSize: _buttonMinSize,
          padding: _buttonPadding,
          shape: _buttonShape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: _buttonMinSize,
          padding: _buttonPadding,
          shape: _buttonShape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          side: const BorderSide(color: AppColors.primary, width: 1.5),
          minimumSize: _buttonMinSize,
          padding: _buttonPadding,
          shape: _buttonShape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          minimumSize: _buttonMinSize,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 12,
          ),
          shape: _buttonShape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size.square(AppSpacing.minTapTarget),
          iconSize: 26,
        ),
      ),
      iconTheme: const IconThemeData(color: AppColors.textPrimary, size: 26),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        labelStyle: textTheme.bodyLarge?.copyWith(
          color: AppColors.textSecondary,
        ),
        floatingLabelStyle: textTheme.bodyLarge?.copyWith(
          color: AppColors.primary,
          fontWeight: FontWeight.w600,
        ),
        hintStyle: textTheme.bodyLarge?.copyWith(
          color: AppColors.textSecondary,
        ),
        errorStyle: textTheme.bodySmall?.copyWith(
          color: AppColors.danger,
          fontWeight: FontWeight.w600,
        ),
        errorMaxLines: 3,
        border: const OutlineInputBorder(
          borderRadius: AppRadius.smAll,
          borderSide: BorderSide(color: AppColors.border, width: 1.5),
        ),
        enabledBorder: const OutlineInputBorder(
          borderRadius: AppRadius.smAll,
          borderSide: BorderSide(color: AppColors.border, width: 1.5),
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: AppRadius.smAll,
          borderSide: BorderSide(color: AppColors.primary, width: 2),
        ),
        errorBorder: const OutlineInputBorder(
          borderRadius: AppRadius.smAll,
          borderSide: BorderSide(color: AppColors.danger, width: 1.5),
        ),
        focusedErrorBorder: const OutlineInputBorder(
          borderRadius: AppRadius.smAll,
          borderSide: BorderSide(color: AppColors.danger, width: 2),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 4,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.lgAll),
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontFamily: AppTypography.fontFamily,
        ),
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          fontFamily: AppTypography.fontFamily,
        ),
        actionsPadding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
      ),
      cardTheme: const CardThemeData(
        color: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.mdAll,
          side: BorderSide(color: AppColors.border),
        ),
      ),
      listTileTheme: ListTileThemeData(
        minVerticalPadding: 12,
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
        titleTextStyle: textTheme.titleMedium?.copyWith(
          fontFamily: AppTypography.fontFamily,
        ),
        subtitleTextStyle: textTheme.bodyMedium?.copyWith(
          fontFamily: AppTypography.fontFamily,
          color: AppColors.textSecondary,
        ),
        iconColor: AppColors.textSecondary,
        selectedColor: AppColors.primary,
        selectedTileColor: AppColors.primaryContainer,
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.border,
        thickness: 1,
        space: AppSpacing.lg,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.textPrimary,
        contentTextStyle: textTheme.bodyLarge?.copyWith(
          fontFamily: AppTypography.fontFamily,
          color: AppColors.surface,
        ),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
        insetPadding: AppSpacing.page,
      ),
      tooltipTheme: TooltipThemeData(
        waitDuration: const Duration(milliseconds: 400),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        textStyle: textTheme.bodySmall?.copyWith(
          fontFamily: AppTypography.fontFamily,
          color: AppColors.surface,
        ),
        decoration: const BoxDecoration(
          color: AppColors.textPrimary,
          borderRadius: AppRadius.smAll,
        ),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.lgAll),
        headerBackgroundColor: AppColors.primary,
        headerForegroundColor: AppColors.onPrimary,
        dayStyle: textTheme.bodyMedium,
        yearStyle: textTheme.bodyMedium,
        weekdayStyle: textTheme.bodySmall?.copyWith(
          fontWeight: FontWeight.w600,
        ),
        todayBorder: const BorderSide(color: AppColors.primary, width: 1.5),
        // Stay range picker: header + the highlighted band of nights.
        rangePickerBackgroundColor: AppColors.surface,
        rangePickerSurfaceTintColor: Colors.transparent,
        rangePickerHeaderBackgroundColor: AppColors.primary,
        rangePickerHeaderForegroundColor: AppColors.onPrimary,
        rangePickerHeaderHeadlineStyle: textTheme.headlineSmall?.copyWith(
          color: AppColors.onPrimary,
          fontFamily: AppTypography.fontFamily,
        ),
        rangePickerHeaderHelpStyle: textTheme.titleSmall?.copyWith(
          color: AppColors.onPrimary,
          fontFamily: AppTypography.fontFamily,
        ),
        rangeSelectionBackgroundColor: AppColors.primaryContainer,
        rangePickerShape: const RoundedRectangleBorder(
          borderRadius: AppRadius.lgAll,
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.onPrimary
              : AppColors.textSecondary,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.primary
              : AppColors.border,
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.accent,
        linearTrackColor: AppColors.border,
      ),
      dropdownMenuTheme: DropdownMenuThemeData(textStyle: textTheme.bodyLarge),
    );
  }
}
