import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/constants/alif_assets.dart';
import '../../../core/theme/alif_colors.dart';
import '../../../core/theme/alif_spacing.dart';
import '../../../core/theme/alif_typography.dart';
import '../../../models/child_profile.dart';
import '../../../services/audio_service.dart';
import '../../../widgets/bobbing.dart';
import '../../../widgets/keyframes.dart';
import '../../../widgets/toy_block.dart';
import '../kids_home_screen.dart' show streakLabel;

bool _reduceMotion(BuildContext context) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// A looping controller that stops when the system asks for reduced motion.
mixin _LoopingAnimation<T extends StatefulWidget>
    on State<T>, TickerProvider {
  late final AnimationController loop =
      AnimationController(vsync: this, duration: loopDuration);

  Duration get loopDuration;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_reduceMotion(context)) {
      loop
        ..stop()
        ..value = 0;
    } else if (!loop.isAnimating) {
      loop.repeat();
    }
  }

  @override
  void dispose() {
    loop.dispose();
    super.dispose();
  }
}

// ── Mascot greeting ─────────────────────────────────────────────────────

class _JumpPose {
  const _JumpPose(this.dx, this.dy, this.rotate, this.sx, this.sy);

  final double dx, dy, rotate, sx, sy;

  static _JumpPose lerp(_JumpPose a, _JumpPose b, double t) => _JumpPose(
        ui.lerpDouble(a.dx, b.dx, t)!,
        ui.lerpDouble(a.dy, b.dy, t)!,
        ui.lerpDouble(a.rotate, b.rotate, t)!,
        ui.lerpDouble(a.sx, b.sx, t)!,
        ui.lerpDouble(a.sy, b.sy, t)!,
      );
}

/// `mascotJump` keyframes from the design.
const _jumpFrames = [
  Keyframe(0, _JumpPose(0, 0, 0, 1, 1)),
  Keyframe(0.25, _JumpPose(-6, -12, -4, 0.97, 1.04)),
  Keyframe(0.5, _JumpPose(0, 0, 0, 1.04, 0.96)),
  Keyframe(0.75, _JumpPose(6, -10, 4, 0.97, 1.04)),
  Keyframe(1, _JumpPose(0, 0, 0, 1, 1)),
];

/// The jumping parrot button and its speech card ("Hi Sarah!").
///
/// Tapping the parrot plays a chirp, speaks a greeting (unless muted),
/// makes the beak dot "talk" and changes the line of text.
class MascotGreeting extends StatefulWidget {
  const MascotGreeting({
    super.key,
    required this.childName,
    required this.talked,
    required this.onTalk,
  });

  final String childName;
  final bool talked;
  final VoidCallback onTalk;

  @override
  State<MascotGreeting> createState() => _MascotGreetingState();
}

class _MascotGreetingState extends State<MascotGreeting>
    with TickerProviderStateMixin, _LoopingAnimation {
  @override
  Duration get loopDuration => const Duration(milliseconds: 2600);

  /// Beak "talk": 6 pulses of 260ms.
  late final AnimationController _beak = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260 * 6),
  );

  Future<void> _talk() async {
    widget.onTalk();
    if (!_reduceMotion(context)) _beak.forward(from: 0);
    final audio = AudioScope.read(context);
    await audio.playGreetingChirp();
    await audio.speak(
      "Hi ${widget.childName}! Welcome back! Let's learn something new!",
    );
  }

  @override
  void dispose() {
    _beak.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.childName;
    return Row(
      children: [
        Semantics(
          button: true,
          label: 'Tap the parrot to hear your welcome greeting',
          excludeSemantics: true,
          child: GestureDetector(
            onTap: _talk,
            child: AnimatedBuilder(
              animation: loop,
              builder: (context, child) {
                final p = sampleKeyframes(
                  _jumpFrames,
                  loop.value,
                  AlifMotion.parrotBounceCurve,
                  _JumpPose.lerp,
                );
                return Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.translationValues(p.dx, p.dy, 0)
                    ..rotateZ(p.rotate * math.pi / 180)
                    ..scaleByDouble(p.sx, p.sy, 1, 1),
                  child: child,
                );
              },
              child: SizedBox(
                width: 96,
                height: 96,
                child: Stack(
                  children: [
                    Container(
                      width: 96,
                      height: 96,
                      clipBehavior: Clip.antiAlias,
                      decoration: const BoxDecoration(
                        color: AlifColors.surfaceContainerLowest,
                        shape: BoxShape.circle,
                      ),
                      foregroundDecoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AlifColors.pistachioGreen,
                          width: 4,
                        ),
                      ),
                      child: Image.asset(
                        AlifAssets.parrotExcited,
                        fit: BoxFit.cover,
                        cacheWidth: (96 * MediaQuery.devicePixelRatioOf(context))
                            .round(),
                      ),
                    ),
                    Positioned(
                      right: 8,
                      bottom: 8,
                      child: AnimatedBuilder(
                        animation: _beak,
                        builder: (context, child) {
                          final phase = (_beak.value * 6) % 1;
                          final s = _beak.isAnimating
                              ? 1 + 0.45 * math.sin(phase * math.pi)
                              : 1.0;
                          return Transform(
                            alignment: Alignment.center,
                            transform: Matrix4.diagonal3Values(1, s, 1),
                            child: child,
                          );
                        },
                        child: Container(
                          width: 16,
                          height: 16,
                          decoration: BoxDecoration(
                            color: AlifColors.amberOrange,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AlifColors.surfaceContainerLowest,
                              width: 2,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: AlifSpacing.gutterMd),
        Expanded(
          child: ToyBlockCard(
            padding: const EdgeInsets.symmetric(
              horizontal: AlifSpacing.gutterMd,
              vertical: AlifSpacing.gutterSm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text('Hi $name!', style: AlifText.titleLg()),
                ),
                const SizedBox(height: AlifSpacing.gutterXs),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    widget.talked
                        ? 'Chirp! Ready for Phonics, Writing, or Stories, $name?'
                        : "Welcome back! Let's learn something new today.",
                    style: AlifText.bodyMd(color: AlifColors.onSurfaceVariant),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ── Streak card ─────────────────────────────────────────────────────────

class StreakCard extends StatelessWidget {
  const StreakCard({super.key, required this.child});

  final ChildProfile child;

  @override
  Widget build(BuildContext context) {
    const tabular = [ui.FontFeature.tabularFigures()];
    return ToyBlockCard(
      color: AlifColors.onPrimaryContainer,
      borderColor: AlifColors.jungleTeal,
      radius: AlifRadius.lg,
      child: Row(
        children: [
          Bobbing(
            child: Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                color: AlifColors.sunnyYellow,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Symbols.local_fire_department,
                color: AlifColors.tangerine,
                fill: 1,
              ),
            ),
          ),
          const SizedBox(width: AlifSpacing.gutterSm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  streakLabel(child),
                  style: AlifText.titleMd(color: AlifColors.onPrimary)
                      .copyWith(fontFeatures: tabular),
                ),
                Text(
                  'Keep learning every day!',
                  style: AlifText.labelSm(color: AlifColors.sunnyYellow),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: AlifSpacing.gutterSm),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AlifSpacing.gutterSm,
              vertical: AlifSpacing.gutterXs,
            ),
            decoration: BoxDecoration(
              color: AlifColors.sunnyYellow,
              borderRadius: BorderRadius.circular(AlifRadius.full),
            ),
            child: Text(
              '+${child.stars} Stars',
              style: AlifText.labelMd().copyWith(fontFeatures: tabular),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Module cards ────────────────────────────────────────────────────────

class ModuleInfo {
  const ModuleInfo({
    required this.title,
    required this.urdu,
    required this.subtitle,
    required this.asset,
    required this.background,
    required this.border,
    required this.accent,
  });

  final String title;
  final String urdu;
  final String subtitle;
  final String asset;
  final Color background;
  final Color border;

  /// Colour of the Urdu name and subtitle.
  final Color accent;
}

class ModuleCard extends StatelessWidget {
  const ModuleCard({
    super.key,
    required this.info,
    required this.onTap,
    this.bobDelay = Duration.zero,
  });

  final ModuleInfo info;
  final VoidCallback onTap;
  final Duration bobDelay;

  @override
  Widget build(BuildContext context) {
    return PressableToyBlock(
      onTap: onTap,
      semanticLabel: '${info.title}: ${info.subtitle}',
      builder: (context, pressed) => ToyBlockSurface(
        pressed: pressed,
        color: info.background,
        edgeColor: info.border,
        borderColor: info.border,
        radius: AlifRadius.xl,
        padding: const EdgeInsets.all(AlifSpacing.gutterMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Bobbing(
              delay: bobDelay,
              child: _Thumb(asset: info.asset, border: info.border, size: 56),
            ),
            const SizedBox(height: AlifSpacing.gutterSm),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  info.urdu,
                  textDirection: TextDirection.rtl,
                  style: AlifText.urdu(size: 16, color: info.accent),
                ),
                const SizedBox(height: AlifSpacing.gutterXs),
                Text(info.title, style: AlifText.titleMd()),
                const SizedBox(height: AlifSpacing.gutterXs),
                Text(info.subtitle, style: AlifText.labelSm(color: info.accent)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class CameraCard extends StatelessWidget {
  const CameraCard({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressableToyBlock(
      onTap: onTap,
      semanticLabel: 'Object Detection Camera: point at toys to hear Urdu names',
      builder: (context, pressed) => ToyBlockSurface(
        pressed: pressed,
        color: AlifColors.sunnyYellow,
        edgeColor: AlifColors.amberOrange,
        borderColor: AlifColors.amberOrange,
        radius: AlifRadius.xl,
        padding: const EdgeInsets.symmetric(
          horizontal: AlifSpacing.gutterMd,
          vertical: AlifSpacing.gutterSm,
        ),
        child: Row(
          children: [
            const Bobbing(
              delay: Duration(milliseconds: 1200),
              child: _Thumb(
                asset: AlifAssets.cardCamera,
                border: AlifColors.primary,
                size: 48,
              ),
            ),
            const SizedBox(width: AlifSpacing.gutterSm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Object Detection Camera', style: AlifText.titleMd()),
                  Text(
                    'Point at toys to hear Urdu names!',
                    style: AlifText.labelSm(
                      color: AlifColors.onSecondaryContainer,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AlifSpacing.gutterSm),
            const Icon(Symbols.arrow_forward, color: AlifColors.onSurface),
          ],
        ),
      ),
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb({required this.asset, required this.border, required this.size});

  final String asset;
  final Color border;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AlifColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AlifRadius.lg),
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AlifRadius.lg),
        border: Border.all(color: border, width: 2),
      ),
      child: Image.asset(
        asset,
        fit: BoxFit.cover,
        cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round(),
      ),
    );
  }
}
