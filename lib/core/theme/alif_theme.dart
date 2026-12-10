import 'package:flutter/material.dart';

import 'alif_colors.dart';
import 'alif_spacing.dart';
import 'alif_typography.dart';

/// Material theme built from the Stitch design tokens.
///
/// Most Stitch components are custom widgets (toy-block buttons, cards,
/// headers), so this theme mainly sets defaults for the Material widgets
/// that remain: text fields, text selection, snack bars and dialogs.
abstract final class AlifTheme {
  static ThemeData get light {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: AlifColors.primary,
      onPrimary: AlifColors.onPrimary,
      primaryContainer: AlifColors.primaryContainer,
      onPrimaryContainer: AlifColors.onPrimaryContainer,
      secondary: AlifColors.secondary,
      onSecondary: Colors.white,
      secondaryContainer: AlifColors.secondaryContainer,
      onSecondaryContainer: AlifColors.onSecondaryContainer,
      tertiary: AlifColors.tertiary,
      onTertiary: Colors.white,
      tertiaryContainer: AlifColors.tertiaryContainer,
      onTertiaryContainer: AlifColors.onTertiaryContainer,
      error: AlifColors.error,
      onError: AlifColors.onError,
      errorContainer: AlifColors.errorContainer,
      onErrorContainer: AlifColors.onErrorContainer,
      surface: AlifColors.surface,
      onSurface: AlifColors.onSurface,
      surfaceContainerLowest: AlifColors.surfaceContainerLowest,
      surfaceContainerLow: AlifColors.surfaceContainerLow,
      surfaceContainer: AlifColors.surfaceContainer,
      surfaceContainerHigh: AlifColors.surfaceContainerHigh,
      surfaceContainerHighest: AlifColors.surfaceContainerHighest,
      onSurfaceVariant: AlifColors.onSurfaceVariant,
      outline: AlifColors.outline,
      outlineVariant: AlifColors.outlineVariant,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AlifColors.primary,
      fontFamily: AlifFonts.capriola,
      textTheme: TextTheme(
        displaySmall: AlifText.displayLgMobile(),
        headlineMedium: AlifText.headlineLgMobile(),
        headlineSmall: AlifText.headlineMd(),
        titleLarge: AlifText.titleLg(),
        titleMedium: AlifText.titleMd(),
        bodyLarge: AlifText.bodyLg(),
        bodyMedium: AlifText.bodyMd(),
        labelLarge: AlifText.labelLg(),
        labelMedium: AlifText.labelMd(),
        labelSmall: AlifText.labelSm(),
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: AlifColors.primary,
        selectionColor: Color(0x66FDCB02),
        selectionHandleColor: AlifColors.primary,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AlifColors.onPrimaryContainer,
        contentTextStyle: AlifText.labelMd(color: AlifColors.onPrimary),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AlifRadius.md),
          side: const BorderSide(
            color: AlifColors.sunnyYellow,
            width: AlifDepth.border,
          ),
        ),
      ),
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
    );
  }
}
