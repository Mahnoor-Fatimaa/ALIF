import 'dart:ui' show lerpDouble;

import 'package:flutter/animation.dart';

/// One CSS-style keyframe: a time (0–1) and a value.
class Keyframe<T> {
  const Keyframe(this.at, this.value);
  final double at;
  final T value;
}

/// Evaluates CSS `@keyframes` the way browsers do: the timing function is
/// applied separately inside each segment between two keyframes.
T sampleKeyframes<T>(
  List<Keyframe<T>> frames,
  double t,
  Curve curve,
  T Function(T a, T b, double t) lerp,
) {
  if (t <= frames.first.at) return frames.first.value;
  for (var i = 0; i < frames.length - 1; i++) {
    final a = frames[i];
    final b = frames[i + 1];
    if (t <= b.at) {
      final local = (t - a.at) / (b.at - a.at);
      return lerp(a.value, b.value, curve.transform(local));
    }
  }
  return frames.last.value;
}

/// A 2D transform pose: offset, rotation (degrees) and scale.
class Pose {
  const Pose({this.dx = 0, this.dy = 0, this.rotate = 0, this.scale = 1});

  final double dx;
  final double dy;
  final double rotate;
  final double scale;

  static const identity = Pose();

  /// Unclamped, so overshooting curves (e.g. the parrot bounce) overshoot.
  static Pose lerp(Pose a, Pose b, double t) => Pose(
        dx: lerpDouble(a.dx, b.dx, t)!,
        dy: lerpDouble(a.dy, b.dy, t)!,
        rotate: lerpDouble(a.rotate, b.rotate, t)!,
        scale: lerpDouble(a.scale, b.scale, t)!,
      );
}
