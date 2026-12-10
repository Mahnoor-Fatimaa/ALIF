import 'package:flutter/animation.dart';

/// Spacing tokens (Tailwind `spacing` in the Stitch design system).
abstract final class AlifSpacing {
  static const double gutterXs = 4;
  static const double gutterSm = 8;
  static const double gutterMd = 16;
  static const double gutterLg = 24;
  static const double gutterXl = 32;
  static const double section = 40;
  static const double pageMargin = 20;
}

/// Corner radii (Tailwind `borderRadius`).
abstract final class AlifRadius {
  static const double sm = 8;
  static const double base = 16; // Tailwind `rounded` (DEFAULT)
  static const double md = 20;
  static const double lg = 24;
  static const double xl = 32;
  static const double full = 9999;
}

/// "Toy-block" depth: elements stand on a thick bottom edge that squashes
/// when pressed (`border-b-4` → `active:border-b-2 active:translate-y-0.5`).
abstract final class AlifDepth {
  static const double edge = 4;
  static const double pressedEdge = 2;
  static const double border = 2;
}

/// Motion tokens (Tailwind `transitionDuration` / `transitionTimingFunction`).
abstract final class AlifMotion {
  static const stateChange = Duration(milliseconds: 120);
  static const stateChangeCurve = Curves.easeOut;

  static const parrotBounce = Duration(milliseconds: 650);
  static const parrotBounceCurve = Cubic(0.34, 1.56, 0.64, 1);

  static const screenShake = Duration(milliseconds: 420);
  static const screenShakeCurve = Curves.easeInOut;

  static const surfaceEnter = Duration(milliseconds: 320);
  static const surfaceEnterCurve = Cubic(0.2, 0, 0, 1);
  static const surfaceExit = Duration(milliseconds: 180);
  static const surfaceExitCurve = Cubic(0.3, 0, 1, 1);
}
