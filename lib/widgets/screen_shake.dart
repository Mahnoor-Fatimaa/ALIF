import 'package:flutter/material.dart';

import '../core/theme/alif_spacing.dart';
import 'keyframes.dart';

/// Shakes its child once when [ScreenShakeState.shake] is called: the
/// Stitch `screenVibrate` animation (420ms, ease-in-out).
///
/// Descendants trigger it with `ScreenShake.maybeOf(context)?.shake()`.
class ScreenShake extends StatefulWidget {
  const ScreenShake({super.key, required this.child});

  final Widget child;

  static ScreenShakeState? maybeOf(BuildContext context) =>
      context.findAncestorStateOfType<ScreenShakeState>();

  @override
  State<ScreenShake> createState() => ScreenShakeState();
}

class ScreenShakeState extends State<ScreenShake>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: AlifMotion.screenShake);

  static const _frames = [
    Keyframe(0.0, Offset.zero),
    Keyframe(0.2, Offset(-5, 3)),
    Keyframe(0.4, Offset(5, -3)),
    Keyframe(0.6, Offset(-4, -2)),
    Keyframe(0.8, Offset(4, 2)),
    Keyframe(1.0, Offset.zero),
  ];

  void shake() {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return;
    _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) => Transform.translate(
        offset: _c.isAnimating
            ? sampleKeyframes(
                _frames,
                _c.value,
                AlifMotion.screenShakeCurve,
                (a, b, t) => Offset.lerp(a, b, t)!,
              )
            : Offset.zero,
        child: child,
      ),
    );
  }
}
