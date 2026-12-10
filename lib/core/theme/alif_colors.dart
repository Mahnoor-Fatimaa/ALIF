import 'package:flutter/painting.dart';

/// Colour tokens from the Stitch design system
/// "Alif — Joyful Urdu Kids Learning".
///
/// Names follow the Stitch/Tailwind token names so screens can be checked
/// against the design HTML one-to-one.
abstract final class AlifColors {
  // ── Brand palette ──────────────────────────────────────────────────────
  /// The yellow every Stitch screen actually renders. The design-system
  /// token is #F9C74F, but each screen overrides it inline to #FDCB02.
  static const sunnyYellow = Color(0xFFFDCB02);
  static const amberOrange = Color(0xFFF8961E);
  static const tangerine = Color(0xFFF3722C);
  static const peachOrange = Color(0xFFF9844A);
  static const coralRed = Color(0xFFF94144);
  static const pistachioGreen = Color(0xFF90BE6D);
  static const jungleTeal = Color(0xFF43AA8B);
  static const deepTeal = Color(0xFF4D908E);
  static const slateBlue = Color(0xFF577590);
  static const ceruleanBlue = Color(0xFF277DA1);

  // ── Light colour roles ─────────────────────────────────────────────────
  static const primary = Color(0xFF006C53);
  static const onPrimary = Color(0xFFFFFFFF);
  static const primaryContainer = Color(0xFF43AA8B);
  static const onPrimaryContainer = Color(0xFF00392B);

  static const secondary = Color(0xFF8C5000);
  static const secondaryContainer = Color(0xFFFF9C26);
  static const onSecondaryContainer = Color(0xFF683A00);

  static const tertiary = Color(0xFF006688);
  static const tertiaryContainer = Color(0xFF54A2C8);
  static const onTertiaryContainer = Color(0xFF003649);

  static const error = Color(0xFFBA1A1A);
  static const onError = Color(0xFFFFFFFF);
  static const errorContainer = Color(0xFFFFDAD6);
  static const onErrorContainer = Color(0xFF93000A);

  static const background = Color(0xFFF6FBF6);
  static const onBackground = Color(0xFF171D1A);
  static const surface = Color(0xFFF6FBF6);
  static const surfaceContainerLowest = Color(0xFFFFFFFF);
  static const surfaceContainerLow = Color(0xFFF0F5F0);
  static const surfaceContainer = Color(0xFFEAEFEB);
  static const surfaceContainerHigh = Color(0xFFE4E9E5);
  static const surfaceContainerHighest = Color(0xFFDFE4DF);
  static const onSurface = Color(0xFF171D1A);
  static const surfaceVariant = Color(0xFFD9E5DE);
  static const onSurfaceVariant = Color(0xFF3E4944);
  static const outline = Color(0xFF6E7A74);
  static const outlineVariant = Color(0xFFBDC9C3);

  // ── Dark-scheme tones that the light screens use as card fills ─────────
  /// Writing card background (Kids Home).
  static const darkTertiary = Color(0xFF84D0F7);

  /// Stories card background (Kids Home).
  static const darkSecondary = Color(0xFFFFB872);

  // ── Poppy-eyes artwork ─────────────────────────────────────────────────
  static const eyeWhite = Color(0xFFFFFFFF);
  static const eyeInk = Color(0xFF171D1A);
  static const eyeIris = Color(0xFF006C53);
}
