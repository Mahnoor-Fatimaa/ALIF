import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../core/constants/alif_assets.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/alif_colors.dart';
import '../../core/theme/alif_spacing.dart';
import '../../models/stories/story_request.dart';
import '../../services/stories/stories_scope.dart';
import '../../services/stories/story_generator.dart';
import '../../widgets/screen_parts.dart';
import '../../widgets/yellow_header.dart';
import 'widgets/stories_parts.dart';

/// Generating story (Stitch `alif_generating_story`).
///
/// Waits for [StoryGenerationService.create]: the AI backend (pending),
/// or after its failure, timeout (20 s) or invalid answer, the stored
/// fallback story (FR28.1). When a story is ready this screen is replaced
/// by the reader. Back cancels the request; a late result is ignored and
/// nothing is saved. If no story can be provided, a retry is offered.
///
/// The animation only shows that work is pending: the bar is
/// indeterminate and the phrases are not progress reports.
class GeneratingStoryScreen extends StatefulWidget {
  const GeneratingStoryScreen({super.key, required this.request});

  final StoryRequest request;

  @override
  State<GeneratingStoryScreen> createState() => _GeneratingStoryScreenState();
}

class _GeneratingStoryScreenState extends State<GeneratingStoryScreen> {
  static const phrases = [
    'چوں چوں! کہانی بن رہی ہے...',
    'رنگ بھرے جا رہے ہیں...',
    'جادوئی الفاظ جُڑ رہے ہیں...',
  ];

  GenerationCancelToken? _token;
  bool _failed = false;
  int _phrase = 0;
  Timer? _phraseTimer;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _create();
    }
  }

  Future<void> _create() async {
    _token?.cancel();
    final token = _token = GenerationCancelToken();
    _phrase = 0;
    if (_failed) setState(() => _failed = false);
    _phraseTimer?.cancel();
    _phraseTimer = Timer.periodic(const Duration(milliseconds: 2200), (_) {
      if (mounted) setState(() => _phrase = (_phrase + 1) % phrases.length);
    });
    try {
      final story = await StoriesScope.of(
        context,
      ).generation.create(widget.request, cancel: token);
      if (!mounted || token.isCancelled) return;
      _phraseTimer?.cancel();
      Navigator.of(
        context,
      ).pushReplacementNamed(AppRoutes.storyReader, arguments: story.id);
    } on StoryGenerationCancelled {
      // The child left; nothing was saved.
    } catch (e) {
      debugPrint('GeneratingStoryScreen: $e');
      if (!mounted || token.isCancelled) return;
      _phraseTimer?.cancel();
      setState(() => _failed = true);
    }
  }

  void _cancel() => _token?.cancel();

  @override
  void dispose() {
    _cancel();
    _phraseTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _cancel();
      },
      child: AlifScaffold(
        body: SafeArea(
          child: FillScrollView(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AlifSpacing.pageMargin,
                vertical: AlifSpacing.gutterLg,
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      RoundIconButton.back(
                        onPressed: () => Navigator.of(context).maybePop(),
                        semanticLabel: 'Back to Create AI Story',
                      ),
                      const Spacer(),
                    ],
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AlifSpacing.gutterMd,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _Bob(
                            enabled: !_failed && !reduceMotion,
                            child: _Bubble(
                              text: _failed
                                  ? 'کہانی ابھی نہیں بن سکی'
                                  : phrases[_phrase],
                            ),
                          ),
                          const SizedBox(height: AlifSpacing.gutterLg),
                          _ParrotStage(hopping: !_failed && !reduceMotion),
                          const SizedBox(height: AlifSpacing.gutterLg),
                          UrduText(
                            _failed
                                ? 'آئیے دوبارہ کوشش کریں!'
                                : 'آپ کی کہانی بن رہی ہے!',
                            size: 28,
                            color: AlifColors.onPrimary,
                            align: TextAlign.center,
                          ),
                          const SizedBox(height: AlifSpacing.gutterLg),
                          if (_failed)
                            StoriesBlockButton(
                              icon: Symbols.refresh,
                              label: 'دوبارہ کوشش کریں',
                              urdu: true,
                              style: StoriesButtonStyle.yellow,
                              onPressed: _create,
                            )
                          else
                            _PendingBar(animate: !reduceMotion),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AlifSpacing.gutterMd),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// White speech bubble (`rounded-xl bg-white border-2 border-amber-orange
/// border-b-4 px-gutter-lg py-gutter-sm`).
class _Bubble extends StatelessWidget {
  const _Bubble({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AlifSpacing.gutterLg,
          vertical: AlifSpacing.gutterSm,
        ),
        decoration: BoxDecoration(
          color: AlifColors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(AlifRadius.xl),
          border: Border.all(color: AlifColors.amberOrange, width: 2),
          boxShadow: const [
            BoxShadow(color: AlifColors.amberOrange, offset: Offset(0, 2)),
          ],
        ),
        child: UrduText(text, align: TextAlign.center),
      ),
    );
  }
}

/// Gentle float of the bubble (`bubblePop`: 2 s, up 4px, scale 1.03).
class _Bob extends StatefulWidget {
  const _Bob({required this.enabled, required this.child});

  final bool enabled;
  final Widget child;

  @override
  State<_Bob> createState() => _BobState();
}

class _BobState extends State<_Bob> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 2),
  );

  @override
  void initState() {
    super.initState();
    if (widget.enabled) _c.repeat();
  }

  @override
  void didUpdateWidget(_Bob old) {
    super.didUpdateWidget(old);
    if (widget.enabled && !_c.isAnimating) _c.repeat();
    if (!widget.enabled) _c.reset();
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
      builder: (context, child) {
        final t = math.sin(_c.value * math.pi); // 0 → 1 → 0
        return Transform.translate(
          offset: Offset(0, -4 * t),
          child: Transform.scale(scale: 1 + 0.03 * t, child: child),
        );
      },
      child: widget.child,
    );
  }
}

/// Yellow circle with the hopping parrot (`w-56 h-56 bg-sunny-yellow
/// border-4 border-amber-orange`, `parrotHop` 1.8 s).
class _ParrotStage extends StatefulWidget {
  const _ParrotStage({required this.hopping});

  final bool hopping;

  @override
  State<_ParrotStage> createState() => _ParrotStageState();
}

class _ParrotStageState extends State<_ParrotStage>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  @override
  void initState() {
    super.initState();
    if (widget.hopping) _c.repeat();
  }

  @override
  void didUpdateWidget(_ParrotStage old) {
    super.didUpdateWidget(old);
    if (widget.hopping && !_c.isAnimating) _c.repeat();
    if (!widget.hopping) _c.reset();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  /// The keyframes 0/25/50/75/100% of `parrotHop`.
  static const _x = [0.0, -10.0, 0.0, 10.0, 0.0];
  static const _y = [0.0, -18.0, 0.0, -16.0, 0.0];
  static const _rot = [-3.0, 4.0, 0.0, -5.0, -3.0];
  static const _sx = [1.0, 1.05, 0.97, 1.05, 1.0];
  static const _sy = [1.0, 0.96, 1.04, 0.96, 1.0];

  static double _at(List<double> k, double t) {
    final p = t * 4;
    final i = p.floor().clamp(0, 3);
    final f = Curves.easeInOut.transform(p - i);
    return k[i] + (k[i + 1] - k[i]) * f;
  }

  @override
  Widget build(BuildContext context) {
    final size = math.min(224.0, MediaQuery.sizeOf(context).width * 0.6);
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        padding: const EdgeInsets.all(AlifSpacing.gutterLg),
        decoration: BoxDecoration(
          color: AlifColors.sunnyYellow,
          shape: BoxShape.circle,
          border: Border.all(color: AlifColors.amberOrange, width: 4),
        ),
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, child) {
            final t = _c.value;
            return Transform.translate(
              offset: Offset(_at(_x, t), _at(_y, t)),
              child: Transform.rotate(
                angle: _at(_rot, t) * math.pi / 180,
                child: Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.diagonal3Values(
                    _at(_sx, t),
                    _at(_sy, t),
                    1,
                  ),
                  child: child,
                ),
              ),
            );
          },
          child: Image.asset(AlifAssets.mascotExcited, fit: BoxFit.contain),
        ),
      ),
    );
  }
}

/// The bar of the design (`w-4/5 h-5 bg-white border-2 border-amber-orange
/// p-1`), indeterminate: a yellow segment slides back and forth because
/// the backend reports no measurable progress.
class _PendingBar extends StatefulWidget {
  const _PendingBar({required this.animate});

  final bool animate;

  @override
  State<_PendingBar> createState() => _PendingBarState();
}

class _PendingBarState extends State<_PendingBar>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void initState() {
    super.initState();
    if (widget.animate) _c.repeat(reverse: true);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'کہانی بن رہی ہے',
      child: FractionallySizedBox(
        widthFactor: 0.8,
        child: Container(
          height: 20,
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: AlifColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(AlifRadius.full),
            border: Border.all(color: AlifColors.amberOrange, width: 2),
          ),
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, child) => Align(
              alignment: Alignment(
                -1 + 2 * Curves.easeInOut.transform(_c.value),
                0,
              ),
              child: child,
            ),
            child: FractionallySizedBox(
              widthFactor: 0.4,
              heightFactor: 1,
              child: Container(
                decoration: BoxDecoration(
                  color: AlifColors.sunnyYellow,
                  borderRadius: BorderRadius.circular(AlifRadius.full),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
