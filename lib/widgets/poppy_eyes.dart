import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme/alif_colors.dart';
import 'keyframes.dart';

/// The cartoon "poppy eyes" used across Stitch screens, drawn from the same
/// SVG geometry (viewBox 136×84): two white ellipses (rx 26, ry 28) with a
/// green iris, dark pupil and a white highlight.
///
/// Each screen uses a variant; the named constructors match them exactly:
///
/// | Constructor          | Screens       | Size   | Brows         | Blink | Look        |
/// |----------------------|---------------|--------|---------------|-------|-------------|
/// | [PoppyEyes.header]   | 6, 10, 14     | 88×52  | dark          | 5s    | 4.4s ±4     |
/// | [PoppyEyes.mini]     | 7, 8, 15, 16  | 68×40  | none, 5 stroke| –     | 4s ±3       |
/// | [PoppyEyes.login]    | 4, 5          | 136×84 | white, bounce | 4.8s  | 4.2s wander |
/// | [PoppyEyes.thinking] | 9             | 112×68 | white, one flat| –    | 4s ±4       |
///
/// Motion stops when the device asks for reduced motion.
class PoppyEyes extends StatefulWidget {
  const PoppyEyes({
    super.key,
    required this.width,
    this.browColor,
    this.thinkingBrow = false,
    this.browBounce = false,
    this.strokeWidth = 4,
    this.blinkDuration,
    this.lookDuration = const Duration(milliseconds: 4400),
    this.lookFrames = _headerLook,
    this.sparkle = false,
    this.onTap,
    this.semanticLabel,
  });

  /// Family Profiles, Manage Children headers.
  const PoppyEyes.header({super.key})
      : width = 88,
        browColor = AlifColors.eyeInk,
        thinkingBrow = false,
        browBounce = false,
        strokeWidth = 4,
        blinkDuration = const Duration(seconds: 5),
        lookDuration = const Duration(milliseconds: 4400),
        lookFrames = _headerLook,
        sparkle = false,
        onTap = null,
        semanticLabel = null;

  /// "Mini watchful" eyes: Kids Home, Child Profile, Avatar builder.
  const PoppyEyes.mini({super.key, this.width = 68})
      : browColor = null,
        thinkingBrow = false,
        browBounce = false,
        strokeWidth = 5,
        blinkDuration = null,
        lookDuration = const Duration(seconds: 4),
        lookFrames = _miniLook,
        sparkle = false,
        onTap = null,
        semanticLabel = null;

  /// Big tappable eyes on the green Login / Sign up screens.
  const PoppyEyes.login({super.key, this.onTap})
      : width = 136,
        browColor = Colors.white,
        thinkingBrow = false,
        browBounce = true,
        strokeWidth = 4,
        blinkDuration = const Duration(milliseconds: 4800),
        lookDuration = const Duration(milliseconds: 4200),
        lookFrames = _loginLook,
        sparkle = true,
        semanticLabel = 'Tap to make the poppy eyes blink';

  /// Thinking eyes on the Parental Gate: one brow raised.
  const PoppyEyes.thinking({super.key})
      : width = 112,
        browColor = Colors.white,
        thinkingBrow = true,
        browBounce = false,
        strokeWidth = 4,
        blinkDuration = null,
        lookDuration = const Duration(seconds: 4),
        lookFrames = _gateLook,
        sparkle = false,
        onTap = null,
        semanticLabel = null;

  static const _headerLook = [
    Keyframe(0.0, Offset.zero),
    Keyframe(0.3, Offset(4, 2)),
    Keyframe(0.7, Offset(-4, 2)),
    Keyframe(1.0, Offset.zero),
  ];
  static const _miniLook = [
    Keyframe(0.0, Offset.zero),
    Keyframe(0.35, Offset(3, 1)),
    Keyframe(0.7, Offset(-3, 1)),
    Keyframe(1.0, Offset.zero),
  ];
  static const _loginLook = [
    Keyframe(0.0, Offset.zero),
    Keyframe(0.2, Offset(5, -2)),
    Keyframe(0.45, Offset(-5, 1)),
    Keyframe(0.7, Offset(3, 4)),
    Keyframe(0.85, Offset.zero),
    Keyframe(1.0, Offset.zero),
  ];
  static const _gateLook = [
    Keyframe(0.0, Offset.zero),
    Keyframe(0.3, Offset(4, -2)),
    Keyframe(0.7, Offset(-4, 2)),
    Keyframe(1.0, Offset.zero),
  ];

  /// Rendered width; height follows the 136:84 ratio.
  final double width;

  /// Eyebrow colour, or null for no eyebrows.
  final Color? browColor;

  /// Right brow drawn flatter and higher (Parental Gate "thinking" look).
  final bool thinkingBrow;

  /// Brows hop up and down with the look loop (Login / Sign up).
  final bool browBounce;

  /// Eye outline width in viewBox units.
  final double strokeWidth;

  /// Blink loop length, or null for no blinking.
  final Duration? blinkDuration;
  final Duration lookDuration;

  /// Iris offsets in viewBox units, as in the design's `eyeLook` keyframes.
  final List<Keyframe<Offset>> lookFrames;

  /// Second, smaller highlight in each iris (Login / Sign up).
  final bool sparkle;

  /// If set, the eyes are tappable and pop to 108% for 220ms.
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  State<PoppyEyes> createState() => _PoppyEyesState();
}

class _PoppyEyesState extends State<PoppyEyes> with TickerProviderStateMixin {
  late final AnimationController _look =
      AnimationController(vsync: this, duration: widget.lookDuration);
  late final AnimationController _blink = AnimationController(
    vsync: this,
    duration: widget.blinkDuration ?? const Duration(seconds: 5),
  );
  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  );

  bool _reduceMotion = false;

  static const _browFrames = [
    Keyframe(0.0, 0.0),
    Keyframe(0.2, -3.0),
    Keyframe(0.7, 1.0),
    Keyframe(1.0, 0.0),
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion) {
      _look.stop();
      _blink.stop();
    } else {
      if (!_look.isAnimating) _look.repeat();
      if (widget.blinkDuration != null && !_blink.isAnimating) _blink.repeat();
    }
  }

  @override
  void dispose() {
    _look.dispose();
    _blink.dispose();
    _pop.dispose();
    super.dispose();
  }

  void _handleTap() {
    if (!_reduceMotion) _pop.forward(from: 0);
    widget.onTap?.call();
  }

  /// Keyframes: closed (scaleY 0.1) at 48% and 97%, open at 46/50/94/100%.
  double _blinkScale(double t) {
    double dip(double start, double mid, double end) {
      if (t <= start || t >= end) return 1;
      final p = t < mid ? (t - start) / (mid - start) : (end - t) / (end - mid);
      return 1 - 0.9 * Curves.easeInOut.transform(p);
    }

    return math.min(dip(0.46, 0.48, 0.50), dip(0.94, 0.97, 1.0));
  }

  @override
  Widget build(BuildContext context) {
    final height = widget.width * 84 / 136;
    // CSS transforms on SVG groups use the SVG's own units, so keyframe
    // offsets apply directly in the 136×84 viewBox.
    final eyes = AnimatedBuilder(
      animation: Listenable.merge([_look, _blink, _pop]),
      builder: (context, _) {
        final look = _reduceMotion
            ? Offset.zero
            : sampleKeyframes(
                  widget.lookFrames,
                  _look.value,
                  Curves.easeInOut,
                  (a, b, t) => Offset.lerp(a, b, t)!,
                );
        final brow = (_reduceMotion || !widget.browBounce)
            ? 0.0
            : sampleKeyframes(
                  _browFrames,
                  _look.value,
                  Curves.easeInOut,
                  (a, b, t) => a + (b - a) * t,
                );
        final pop = 1 + 0.08 * math.sin(_pop.value * math.pi);
        return Transform.scale(
          scale: pop,
          child: CustomPaint(
            size: Size(widget.width, height),
            painter: _EyesPainter(
              look: look,
              browOffset: brow,
              blink: (_reduceMotion || widget.blinkDuration == null)
                  ? 1
                  : _blinkScale(_blink.value),
              browColor: widget.browColor,
              thinkingBrow: widget.thinkingBrow,
              strokeWidth: widget.strokeWidth,
              sparkle: widget.sparkle,
            ),
          ),
        );
      },
    );

    if (widget.onTap == null) return ExcludeSemantics(child: eyes);
    return Semantics(
      button: true,
      label: widget.semanticLabel ?? 'Poppy eyes',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _handleTap,
        child: eyes,
      ),
    );
  }
}

class _EyesPainter extends CustomPainter {
  _EyesPainter({
    required this.look,
    required this.browOffset,
    required this.blink,
    required this.browColor,
    required this.thinkingBrow,
    required this.strokeWidth,
    required this.sparkle,
  });

  final Offset look;
  final double browOffset;
  final double blink;
  final Color? browColor;
  final bool thinkingBrow;
  final double strokeWidth;
  final bool sparkle;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 136, size.height / 84);

    final browColor = this.browColor;
    if (browColor != null) {
      final brows = Paint()
        ..color = browColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round;
      canvas.save();
      canvas.translate(0, browOffset);
      // M22 14C28 7 42 7 48 13
      canvas.drawPath(
        Path()
          ..moveTo(22, 14)
          ..cubicTo(28, 7, 42, 7, 48, 13),
        brows,
      );
      // Normal: M88 13C94 7 108 7 114 14 · Thinking: M88 16C94 12 108 12 114 16
      canvas.drawPath(
        thinkingBrow
            ? (Path()
              ..moveTo(88, 16)
              ..cubicTo(94, 12, 108, 12, 114, 16))
            : (Path()
              ..moveTo(88, 13)
              ..cubicTo(94, 7, 108, 7, 114, 14)),
        brows,
      );
      canvas.restore();
    }

    final ink = Paint()
      ..color = AlifColors.eyeInk
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    for (final cx in const [38.0, 98.0]) {
      canvas.save();
      // Blink squashes each eye around its own centre (fill-box origin).
      canvas.translate(cx, 48);
      canvas.scale(1, blink);
      canvas.translate(-cx, -48);

      final eyeRect =
          Rect.fromCenter(center: Offset(cx, 48), width: 52, height: 56);
      canvas.drawOval(eyeRect, Paint()..color = AlifColors.eyeWhite);

      // Keep the iris inside the eye while it looks around.
      canvas.save();
      canvas.clipPath(Path()..addOval(eyeRect));
      final iris = Offset(cx + 2, 49) + look;
      canvas.drawCircle(iris, 14, Paint()..color = AlifColors.eyeIris);
      canvas.drawCircle(iris, 8, Paint()..color = AlifColors.eyeInk);
      final white = Paint()..color = AlifColors.eyeWhite;
      canvas.drawCircle(iris + const Offset(5, -6), 4.5, white);
      if (sparkle) canvas.drawCircle(iris + const Offset(-5, 5), 2, white);
      canvas.restore();

      canvas.drawOval(eyeRect, ink);
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_EyesPainter old) =>
      old.look != look ||
      old.browOffset != browOffset ||
      old.blink != blink ||
      old.browColor != browColor ||
      old.thinkingBrow != thinkingBrow ||
      old.strokeWidth != strokeWidth ||
      old.sparkle != sparkle;
}
