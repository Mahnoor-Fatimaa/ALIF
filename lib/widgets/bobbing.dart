import 'package:flutter/material.dart';

import 'keyframes.dart';

/// Floats its child up by [distance] px and back (`iconBob` 3s,
/// `avatarBounce` 3s). [delay] works like a CSS `animation-delay` on an
/// infinite loop. Still when the system asks for reduced motion.
class Bobbing extends StatefulWidget {
  const Bobbing({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.distance = 3,
    this.period = const Duration(seconds: 3),
  });

  final Widget child;
  final Duration delay;
  final double distance;
  final Duration period;

  @override
  State<Bobbing> createState() => _BobbingState();
}

class _BobbingState extends State<Bobbing> with SingleTickerProviderStateMixin {
  late final AnimationController _loop =
      AnimationController(vsync: this, duration: widget.period);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce) {
      _loop
        ..stop()
        ..value = 0;
    } else if (!_loop.isAnimating) {
      _loop.repeat();
    }
  }

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shift = widget.delay.inMilliseconds / widget.period.inMilliseconds;
    return AnimatedBuilder(
      animation: _loop,
      builder: (context, child) {
        if (!_loop.isAnimating) return child!;
        final dy = sampleKeyframes<double>(
          [
            const Keyframe(0, 0),
            Keyframe(0.5, -widget.distance),
            const Keyframe(1, 0),
          ],
          (_loop.value - shift) % 1,
          Curves.easeInOut,
          (a, b, t) => a + (b - a) * t,
        );
        return Transform.translate(offset: Offset(0, dy), child: child);
      },
      child: widget.child,
    );
  }
}
