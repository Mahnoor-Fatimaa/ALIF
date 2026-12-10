import 'package:flutter/painting.dart';

import 'alif_colors.dart';

/// Font families bundled in `assets/fonts/` (declared in pubspec.yaml).
abstract final class AlifFonts {
  /// Display and headline text.
  static const String boogaloo = 'Boogaloo';

  /// Title, body and label text.
  static const String capriola = 'Capriola';

  /// Urdu text (Nastaliq script).
  static const String nastaliq = 'NotoNastaliqUrdu';
}

/// Type scale from the Stitch design system. Sizes, line heights and letter
/// spacing match the Tailwind `fontSize` tokens exactly; every token is
/// weight 400.
abstract final class AlifText {
  static TextStyle _style(
    String family,
    double size,
    double lineHeight,
    double letterSpacing, {
    Color color = AlifColors.onSurface,
    FontWeight weight = FontWeight.w400,
  }) {
    return TextStyle(
      fontFamily: family,
      fontSize: size,
      height: lineHeight / size,
      letterSpacing: letterSpacing,
      fontWeight: weight,
      // Capriola and Noto Nastaliq are variable fonts.
      fontVariations: [FontVariation.weight(weight.value.toDouble())],
      color: color,
    );
  }

  // Display & headline: Boogaloo
  static TextStyle displayLgMobile({Color color = AlifColors.onSurface}) =>
      _style(AlifFonts.boogaloo, 32, 36, 0.25, color: color);
  static TextStyle headlineLgMobile({Color color = AlifColors.onSurface}) =>
      _style(AlifFonts.boogaloo, 28, 34, 0.2, color: color);
  static TextStyle headlineMd({Color color = AlifColors.onSurface}) =>
      _style(AlifFonts.boogaloo, 24, 30, 0.15, color: color);

  // Title, body, label: Capriola
  static TextStyle titleLg({Color color = AlifColors.onSurface}) =>
      _style(AlifFonts.capriola, 20, 28, 0, color: color);
  static TextStyle titleMd({Color color = AlifColors.onSurface}) =>
      _style(AlifFonts.capriola, 16, 24, 0.1, color: color);
  static TextStyle bodyLg({Color color = AlifColors.onSurface}) =>
      _style(AlifFonts.capriola, 16, 24, 0, color: color);
  static TextStyle bodyMd({Color color = AlifColors.onSurface}) =>
      _style(AlifFonts.capriola, 14, 20, 0.1, color: color);
  static TextStyle labelLg({Color color = AlifColors.onSurface}) =>
      _style(AlifFonts.capriola, 15, 20, 0.2, color: color);
  static TextStyle labelMd({Color color = AlifColors.onSurface}) =>
      _style(AlifFonts.capriola, 13, 18, 0.2, color: color);
  static TextStyle labelSm({Color color = AlifColors.onSurface}) =>
      _style(AlifFonts.capriola, 11, 16, 0.3, color: color);

  /// Urdu text. Stitch applies the Latin token sizes (e.g. `title-md`,
  /// `label-md`) to Urdu labels, so pass the same size here. Line height is
  /// left to the font: Nastaliq needs extra vertical room.
  static TextStyle urdu({
    double size = 16,
    Color color = AlifColors.onSurface,
    FontWeight weight = FontWeight.w400,
  }) {
    return TextStyle(
      fontFamily: AlifFonts.nastaliq,
      fontSize: size,
      fontWeight: weight,
      fontVariations: [FontVariation.weight(weight.value.toDouble())],
      color: color,
    );
  }
}
