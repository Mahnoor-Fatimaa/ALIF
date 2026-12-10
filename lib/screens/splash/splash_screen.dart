import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/constants/alif_assets.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/alif_colors.dart';
import '../../core/theme/alif_spacing.dart';
import '../../core/theme/alif_typography.dart';
import '../../state/session_scope.dart';
import '../../widgets/screen_parts.dart';
import '../../widgets/urdu_letter_backdrop.dart';

/// Screen 1 — Splash. Shown on every launch, then:
/// * first launch ever → Intro (2);
/// * otherwise → Welcome back (3), which continues to 6 or 4.
///
/// Stitch has no screen 1 design yet; this placeholder follows the design
/// system (sunny yellow, parrot, Boogaloo title, Urdu "الف").
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, this.duration = const Duration(seconds: 2)});

  final Duration duration;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bounce = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  );
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.duration, _continue);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce) {
      _bounce.stop();
    } else if (!_bounce.isAnimating) {
      _bounce.repeat();
    }
    precacheImage(const AssetImage(AlifAssets.mascotWelcoming), context);
  }

  void _continue() {
    if (!mounted) return;
    final session = SessionScope.read(context);
    Navigator.of(context).pushReplacementNamed(
      session.onboardingSeen ? AppRoutes.welcomeBack : AppRoutes.intro,
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _bounce.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlifScaffold(
      background: AlifColors.sunnyYellow,
      body: Stack(
        children: [
          const Positioned.fill(
            child: UrduLetterBackdrop(
              primaryColor: AlifColors.primary,
              primaryOpacity: 0.12,
              secondaryColor: Colors.white,
              secondaryOpacity: 0.45,
            ),
          ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedBuilder(
                  animation: _bounce,
                  builder: (context, child) => Transform.translate(
                    offset: Offset(
                      0,
                      -10 * math.sin(_bounce.value * math.pi).abs(),
                    ),
                    child: child,
                  ),
                  child: Image.asset(
                    AlifAssets.mascotWelcoming,
                    width: 180,
                    height: 180,
                    fit: BoxFit.contain,
                    semanticLabel: 'Alif green parrot mascot',
                  ),
                ),
                const SizedBox(height: AlifSpacing.gutterMd),
                Text(
                  'Alif',
                  style: AlifText.displayLgMobile().copyWith(
                    fontSize: 56,
                    height: 1,
                  ),
                ),
                Text(
                  'الف',
                  textDirection: TextDirection.rtl,
                  style: AlifText.urdu(
                    size: 28,
                    color: AlifColors.primary,
                    weight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AlifSpacing.gutterSm),
                Text(
                  'Joyful Urdu learning for kids',
                  style: AlifText.labelMd(color: AlifColors.onSurfaceVariant),
                ),
                const SizedBox(height: AlifSpacing.gutterLg),
                _LoadingDots(animation: _bounce),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadingDots extends StatelessWidget {
  const _LoadingDots({required this.animation});

  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading',
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, _) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 3; i++)
              Container(
                width: 10,
                height: 10,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  color: AlifColors.primary.withValues(
                    alpha: 0.35 +
                        0.65 *
                            math
                                .sin(((animation.value - i * 0.2) % 1) * math.pi)
                                .abs(),
                  ),
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
