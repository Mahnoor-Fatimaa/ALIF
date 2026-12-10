import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../core/constants/alif_assets.dart';
import '../core/theme/alif_colors.dart';
import '../core/theme/alif_spacing.dart';
import '../services/audio_service.dart';
import 'keyframes.dart';
import 'screen_shake.dart';

/// The free-roaming parrot from the Parrot Welcome screens (2 and 3).
///
/// Behaviour copied from the Stitch design:
/// * roams around (translate, tilt and grow up to 148%) on a 5.6s loop;
/// * changes expression every 1.8s: welcoming → excited → kiss;
/// * three hearts / music notes float up above its head;
/// * **tap to kiss**: shows the kiss face, plays the chirp, buzzes, zooms
///   for 900ms and shakes the nearest [ScreenShake]; roaming resumes after
///   950ms.
class ParrotMascot extends StatefulWidget {
  const ParrotMascot({super.key, this.width = 240, this.onKiss});

  /// Image width (`w-60` = 240px in the design).
  final double width;

  /// Called after each kiss, e.g. for analytics or tests.
  final VoidCallback? onKiss;

  @override
  State<ParrotMascot> createState() => _ParrotMascotState();
}

class _ParrotMascotState extends State<ParrotMascot>
    with TickerProviderStateMixin {
  static const _expressions = [
    AlifAssets.mascotWelcoming,
    AlifAssets.mascotExcited,
    AlifAssets.mascotKiss,
  ];

  // parrotRoam, 5.6s, cubic-bezier(0.34, 1.56, 0.64, 1) per segment.
  static const _roamFrames = [
    Keyframe(0.00, Pose.identity),
    Keyframe(0.20, Pose(dx: -44, dy: -55, rotate: -7, scale: 1.05)),
    Keyframe(0.42, Pose(dx: 42, dy: -35, rotate: 7, scale: 1.08)),
    Keyframe(0.68, Pose(dx: 0, dy: -10, rotate: -2, scale: 1.46)),
    Keyframe(0.82, Pose(dx: 0, dy: -6, rotate: 2, scale: 1.48)),
    Keyframe(1.00, Pose.identity),
  ];

  // parrotKissZoom, 900ms, same curve.
  static const _kissFrames = [
    Keyframe(0.00, Pose.identity),
    Keyframe(0.40, Pose(dy: -12, rotate: -3, scale: 1.58)),
    Keyframe(0.65, Pose(dy: -8, rotate: 3, scale: 1.62)),
    Keyframe(1.00, Pose.identity),
  ];

  late final AnimationController _roam = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 5600),
  );
  late final AnimationController _kiss = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  late final AnimationController _hearts = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  Timer? _expressionTimer;
  Timer? _resumeTimer;
  int _expression = 0;
  bool _kissing = false;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _expressionTimer = Timer.periodic(
      const Duration(milliseconds: 1800),
      (_) => setState(() => _expression = (_expression + 1) % 3),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion) {
      _roam.stop();
      _hearts.stop();
    } else {
      if (!_kissing && !_roam.isAnimating) _roam.repeat();
      if (!_hearts.isAnimating) _hearts.repeat();
    }
    // Decode the other faces now so expression swaps don't flicker.
    for (final asset in _expressions) {
      precacheImage(AssetImage(asset), context);
    }
  }

  @override
  void dispose() {
    _expressionTimer?.cancel();
    _resumeTimer?.cancel();
    _roam.dispose();
    _kiss.dispose();
    _hearts.dispose();
    super.dispose();
  }

  void _onTap() {
    final audio = AudioScope.read(context);
    setState(() {
      _expression = 2; // kiss face
      _kissing = true;
    });
    audio.playKissChirp();
    audio.kissHaptic();
    ScreenShake.maybeOf(context)?.shake();

    if (!_reduceMotion) {
      _roam.stop();
      _kiss.forward(from: 0);
    }
    _resumeTimer?.cancel();
    _resumeTimer = Timer(const Duration(milliseconds: 950), () {
      if (!mounted) return;
      setState(() => _kissing = false);
      _kiss.reset();
      if (!_reduceMotion) _roam.repeat();
    });
    widget.onKiss?.call();
  }

  Pose get _pose {
    if (_reduceMotion) return Pose.identity;
    if (_kissing) {
      return sampleKeyframes(
        _kissFrames,
        _kiss.value,
        AlifMotion.parrotBounceCurve,
        Pose.lerp,
      );
    }
    return sampleKeyframes(
      _roamFrames,
      _roam.value,
      AlifMotion.parrotBounceCurve,
      Pose.lerp,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Alif green parrot mascot. Tap for a kiss!',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _onTap,
        child: AnimatedBuilder(
          animation: Listenable.merge([_roam, _kiss]),
          builder: (context, child) {
            final p = _pose;
            return Transform.translate(
              offset: Offset(p.dx, p.dy),
              child: Transform.rotate(
                angle: p.rotate * math.pi / 180,
                child: Transform.scale(scale: p.scale, child: child),
              ),
            );
          },
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.topCenter,
            children: [
              // The three faces have different aspect ratios (283×236,
              // 258×250, 220×237); a fixed square box keeps the parrot from
              // jumping when the face changes or before the image loads.
              Image.asset(
                _expressions[_expression],
                width: widget.width,
                height: widget.width,
                fit: BoxFit.contain,
                gaplessPlayback: true,
              ),
              Positioned(
                top: -32,
                left: 0,
                right: 0,
                child: _FloatingHearts(
                  animation: _hearts,
                  visible: !_reduceMotion,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Hearts and a music note rising above the parrot (`heartFloat`, 1.4s,
/// staggered by 350ms).
class _FloatingHearts extends StatelessWidget {
  const _FloatingHearts({required this.animation, required this.visible});

  final Animation<double> animation;
  final bool visible;

  static const _icons = [
    (Symbols.favorite, AlifColors.coralRed, 0),
    (Symbols.music_note, AlifColors.primary, 350),
    (Symbols.favorite, AlifColors.tangerine, 700),
  ];

  @override
  Widget build(BuildContext context) {
    if (!visible) return const SizedBox.shrink();
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, _) => Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (final (i, (icon, color, delayMs)) in _icons.indexed) ...[
              if (i > 0) const SizedBox(width: AlifSpacing.gutterLg),
              _heart(icon, color, delayMs),
            ],
          ],
        ),
      ),
    );
  }

  Widget _heart(IconData icon, Color color, int delayMs) {
    // Shift each icon's phase by its animation-delay.
    final t = (animation.value - delayMs / 1400) % 1.0;
    final eased = Curves.easeOut.transform(t);
    final dy = 12 + (-56 - 12) * eased;
    final scale = 0.6 + (1.25 - 0.6) * eased;
    final opacity = t < 0.3 ? t / 0.3 : 1 - (t - 0.3) / 0.7;
    return Opacity(
      opacity: opacity.clamp(0.0, 1.0),
      child: Transform.translate(
        offset: Offset(0, dy),
        child: Transform.scale(
          scale: scale,
          child: Icon(icon, color: color, fill: 1, size: 24),
        ),
      ),
    );
  }
}
