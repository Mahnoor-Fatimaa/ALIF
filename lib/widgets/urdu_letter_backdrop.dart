import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme/alif_colors.dart';
import '../core/theme/alif_typography.dart';

/// The flowing, low-opacity Urdu letters behind Stitch screens.
///
/// Two layers, positioned on the design's 390×884 canvas and scaled to
/// cover the screen (SVG `xMidYMid slice`):
/// * yellow letters at 28% opacity, drifting on a 7s loop;
/// * white letters at 22% opacity, drifting the other way on an 8.5s loop.
///
/// Purely decorative: ignores touches and is hidden from screen readers.
/// Motion stops when the device asks for reduced motion.
class UrduLetterBackdrop extends StatefulWidget {
  const UrduLetterBackdrop({
    super.key,
    this.primaryColor = AlifColors.sunnyYellow,
    this.primaryOpacity = 0.28,
    this.secondaryColor = Colors.white,
    this.secondaryOpacity = 0.22,
  });

  final Color primaryColor;
  final double primaryOpacity;
  final Color secondaryColor;
  final double secondaryOpacity;

  @override
  State<UrduLetterBackdrop> createState() => _UrduLetterBackdropState();
}

class _UrduLetterBackdropState extends State<UrduLetterBackdrop>
    with TickerProviderStateMixin {
  late final AnimationController _slow = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 7000),
  );
  late final AnimationController _alt = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 8500),
  );
  bool _reduceMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion) {
      _slow.stop();
      _alt.stop();
    } else {
      if (!_slow.isAnimating) _slow.repeat();
      if (!_alt.isAnimating) _alt.repeat();
    }
  }

  @override
  void dispose() {
    _slow.dispose();
    _alt.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: Listenable.merge([_slow, _alt]),
            builder: (context, _) => CustomPaint(
              size: Size.infinite,
              painter: _LettersPainter(
                slowT: _reduceMotion ? 0 : _slow.value,
                altT: _reduceMotion ? 0 : _alt.value,
                primary: widget.primaryColor
                    .withValues(alpha: widget.primaryOpacity),
                secondary: widget.secondaryColor
                    .withValues(alpha: widget.secondaryOpacity),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

typedef _Glyph = (String letter, double x, double y, double size);

class _LettersPainter extends CustomPainter {
  _LettersPainter({
    required this.slowT,
    required this.altT,
    required this.primary,
    required this.secondary,
  });

  final double slowT;
  final double altT;
  final Color primary;
  final Color secondary;

  // Letter positions copied from the Stitch SVG (x, baseline y, font size).
  static const List<_Glyph> _yellow = [
    ('ا', 14, 235, 40), ('ب', 180, 218, 38), ('س', 342, 248, 42),
    ('ت', 182, 345, 44), ('م', 8, 470, 38), ('ی', 352, 485, 40),
    ('ق', 184, 555, 46), ('ل', 12, 695, 40), ('ر', 348, 705, 42),
    ('ع', 182, 785, 44),
  ];
  static const List<_Glyph> _white = [
    ('پ', 92, 228, 36), ('ج', 274, 236, 38), ('ش', 10, 360, 38),
    ('ن', 346, 375, 36), ('ک', 182, 445, 40), ('ح', 184, 645, 42),
    ('د', 88, 790, 36), ('و', 278, 792, 38), ('ہ', 14, 795, 34),
    ('ف', 348, 795, 36),
  ];

  /// CSS transforms on SVG groups resolve percentages against the view box
  /// and rotate about its top-left corner (`transform-box: view-box`), so
  /// the browser moves the letters relative to the 884-unit-tall canvas.
  static const double _layerHeight = 884;

  @override
  void paint(Canvas canvas, Size size) {
    // xMidYMid slice: scale to cover, centre the 390×884 canvas.
    final scale = math.max(size.width / 390, size.height / 884);
    canvas.save();
    canvas.translate(
      (size.width - 390 * scale) / 2,
      (size.height - 884 * scale) / 2,
    );
    canvas.scale(scale);

    // letterFallSlow: y −12% → +6% → −12%, x 0 → 6 → 0, rotate −4° → 4° → −4°.
    final s = Curves.easeInOut.transform(slowT < 0.5 ? slowT * 2 : 2 - slowT * 2);
    _paintLayer(
      canvas,
      _yellow,
      primary,
      dx: 6 * s,
      dy: _layerHeight * (-0.12 + 0.18 * s),
      degrees: -4 + 8 * s,
    );

    // letterFallAlt: y +8% → −8% → +8%, x 0 → −6 → 0, rotate 5° → −5° → 5°.
    final a = Curves.easeInOut.transform(altT < 0.5 ? altT * 2 : 2 - altT * 2);
    _paintLayer(
      canvas,
      _white,
      secondary,
      dx: -6 * a,
      dy: _layerHeight * (0.08 - 0.16 * a),
      degrees: 5 - 10 * a,
    );
    canvas.restore();
  }

  void _paintLayer(
    Canvas canvas,
    List<_Glyph> glyphs,
    Color color, {
    required double dx,
    required double dy,
    required double degrees,
  }) {
    canvas.save();
    // translate3d(...) rotate(...), applied about the canvas origin.
    canvas.translate(dx, dy);
    canvas.rotate(degrees * math.pi / 180);

    for (final glyph in glyphs) {
      final (tp, baseline) = _layout(glyph, color);
      // SVG y is the baseline; TextPainter paints from the top.
      tp.paint(canvas, Offset(glyph.$2, glyph.$3 - baseline));
    }
    canvas.restore();
  }

  /// Laid-out letters are cached: layout is the expensive part and the
  /// letters never change, only the canvas transform does.
  static final Map<(_Glyph, Color), (TextPainter, double)> _cache = {};

  static (TextPainter, double) _layout(_Glyph glyph, Color color) {
    return _cache.putIfAbsent((glyph, color), () {
      final (letter, _, _, fontSize) = glyph;
      final tp = TextPainter(
        text: TextSpan(
          text: letter,
          style: AlifText.urdu(
            size: fontSize,
            color: color,
            weight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.rtl,
      )..layout();
      return (tp, tp.computeDistanceToActualBaseline(TextBaseline.alphabetic));
    });
  }

  @override
  bool shouldRepaint(_LettersPainter old) =>
      old.slowT != slowT ||
      old.altT != altT ||
      old.primary != primary ||
      old.secondary != secondary;
}
