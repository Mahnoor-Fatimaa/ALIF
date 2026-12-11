import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/alif_colors.dart';
import '../../core/theme/alif_spacing.dart';
import '../../core/theme/alif_typography.dart';
import '../../models/stories/generated_story.dart';
import '../../services/audio_service.dart';
import '../../services/stories/stories_scope.dart';
import '../../state/session_scope.dart';
import '../../widgets/screen_parts.dart';
import '../../widgets/toy_block.dart';
import '../../widgets/yellow_header.dart';
import 'story_reader_controller.dart';
import 'widgets/stories_parts.dart';
import 'widgets/story_complete_dialog.dart';

/// Story reader (Stitch `alif_ai_story_reader_1`; completion pop-up from
/// `alif_ai_story_reader_2`, SRS M17).
///
/// Shows one scene at a time with its picture and Urdu text, narrated by
/// on-device TTS or, without an Urdu voice, advanced on a reading timer.
/// When the last scene ends the Story Completed pop-up appears, every
/// time the story is completed.
class StoryReaderScreen extends StatefulWidget {
  const StoryReaderScreen({super.key, required this.storyId});

  final String storyId;

  @override
  State<StoryReaderScreen> createState() => _StoryReaderScreenState();
}

class _StoryReaderScreenState extends State<StoryReaderScreen>
    with WidgetsBindingObserver {
  late final StoriesServices _services;
  String? _childId;
  StoryReaderController? _reader;
  int _shownCompletions = 0;
  bool _ready = false;
  bool _openingQuiz = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    _services = StoriesScope.of(context);
    _childId = SessionScope.read(context).selectedChild?.id;
    final story = _story;
    if (story == null) return;
    final audio = AudioScope.read(context);
    audio.stop(); // nothing else may talk over the story
    final reader = _reader = StoryReaderController(
      scenes: [for (final s in story.scenes) s.text],
      narrator: _services.newNarrator(),
      soundOn: audio.soundOn,
    )..addListener(_onReader);
    // Start after the first frame: never notify while building.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) reader.start();
    });
  }

  GeneratedStory? get _story {
    final childId = _childId;
    return childId == null
        ? null
        : _services.history.find(childId, widget.storyId);
  }

  void _onReader() {
    final reader = _reader!;
    if (reader.completions > _shownCompletions) {
      _shownCompletions = reader.completions;
      if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) {
        showStoryCompleteDialog(context, onStartTest: _startTest);
      }
    }
    if (mounted) setState(() {});
  }

  /// Opens the quiz on this story, above the reader (Back returns here).
  /// Each opening is a new attempt with freshly requested questions.
  Future<void> _startTest() async {
    if (_openingQuiz || !mounted) return;
    _openingQuiz = true;
    await Navigator.of(
      context,
    ).pushNamed(AppRoutes.storyQuiz, arguments: widget.storyId);
    _openingQuiz = false;
  }

  Future<void> _toggleBookmark(GeneratedStory story) async {
    await _services.history.setBookmarked(
      story.childId,
      story.id,
      !story.bookmarked,
    );
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _reader?.pause();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _reader
      ?..removeListener(_onReader)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final story = _story;
    final reader = _reader;
    if (story == null || reader == null) {
      return AlifScaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AlifSpacing.pageMargin),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RoundIconButton.back(
                  onPressed: () => Navigator.of(context).maybePop(),
                  semanticLabel: 'واپس جائیں',
                ),
                const Spacer(),
                const StoriesMessageCard(
                  icon: Symbols.menu_book,
                  message: 'یہ کہانی نہیں مل سکی',
                ),
                const Spacer(),
              ],
            ),
          ),
        ),
      );
    }
    final scene = story.scenes[reader.scene];
    return AlifScaffold(
      body: Column(
        children: [
          _ReaderHeader(
            title: story.title,
            bookmarked: story.bookmarked,
            onBack: () => Navigator.of(context).maybePop(),
            onBookmark: () => _toggleBookmark(story),
          ),
          Expanded(
            child: FillScrollView(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AlifSpacing.pageMargin,
                  vertical: AlifSpacing.gutterMd,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!story.isAi) ...[
                      _StoredStoryNote(matchesRequest: story.matchesRequest),
                      const SizedBox(height: AlifSpacing.gutterMd),
                    ],
                    _SceneFrame(
                      image: scene.image,
                      index: reader.scene,
                      count: reader.sceneCount,
                      title: story.title,
                    ),
                    const SizedBox(height: AlifSpacing.gutterSm),
                    _SceneDots(index: reader.scene, count: reader.sceneCount),
                    const SizedBox(height: AlifSpacing.gutterMd),
                    _SceneText(text: scene.text, mode: reader.mode),
                    const SizedBox(height: AlifSpacing.gutterMd),
                    const Spacer(),
                    _NarrationControls(reader: reader),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Yellow header: back, story title, bookmark
/// (`py-gutter-sm`, title `title-md`).
class _ReaderHeader extends StatelessWidget {
  const _ReaderHeader({
    required this.title,
    required this.bookmarked,
    required this.onBack,
    required this.onBookmark,
  });

  final String title;
  final bool bookmarked;
  final VoidCallback onBack;
  final VoidCallback onBookmark;

  @override
  Widget build(BuildContext context) {
    return YellowHeader(
      padding: const EdgeInsets.symmetric(
        horizontal: AlifSpacing.pageMargin,
        vertical: AlifSpacing.gutterSm,
      ),
      child: Row(
        children: [
          RoundIconButton.back(onPressed: onBack, semanticLabel: 'واپس جائیں'),
          const SizedBox(width: AlifSpacing.gutterSm),
          Expanded(
            child: Semantics(
              header: true,
              child: UrduText(title, align: TextAlign.center, maxLines: 2),
            ),
          ),
          const SizedBox(width: AlifSpacing.gutterSm),
          Semantics(
            button: true,
            toggled: bookmarked,
            label: 'کہانی محفوظ کریں',
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onBookmark,
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AlifColors.primary,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AlifColors.surfaceContainerLowest,
                    width: 2,
                  ),
                ),
                child: Icon(
                  Symbols.bookmark,
                  color: AlifColors.sunnyYellow,
                  fill: bookmarked ? 1 : 0,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Says plainly that this is a stored story, not an AI story (FR28.1).
class _StoredStoryNote extends StatelessWidget {
  const _StoredStoryNote({required this.matchesRequest});

  final bool matchesRequest;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AlifSpacing.gutterSm),
      decoration: BoxDecoration(
        color: AlifColors.onPrimaryContainer,
        borderRadius: BorderRadius.circular(AlifRadius.lg),
        border: Border.all(color: AlifColors.sunnyYellow, width: 2),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AlifSpacing.gutterSm,
              vertical: AlifSpacing.gutterXs,
            ),
            decoration: BoxDecoration(
              color: AlifColors.sunnyYellow,
              borderRadius: BorderRadius.circular(AlifRadius.full),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Symbols.menu_book,
                  size: 18,
                  color: AlifColors.primary,
                  fill: 1,
                ),
                SizedBox(width: AlifSpacing.gutterXs),
                UrduText('تیار کہانی', size: 12),
              ],
            ),
          ),
          const SizedBox(width: AlifSpacing.gutterSm),
          Expanded(
            child: UrduText(
              matchesRequest
                  ? 'AI کہانی ابھی نہیں بن سکی، یہ ہماری تیار کہانی ہے۔'
                  : 'AI کہانی ابھی نہیں بن سکی، اس لیے آپ کی پسند کے بجائے یہ ہماری تیار کہانی ہے۔',
              size: 12,
              color: AlifColors.onPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Scene picture with the "n / N" badge (`h-60 rounded-xl border-2
/// border-amber-orange border-b-4`).
class _SceneFrame extends StatelessWidget {
  const _SceneFrame({
    required this.image,
    required this.index,
    required this.count,
    required this.title,
  });

  final String? image;
  final int index;
  final int count;
  final String title;

  @override
  Widget build(BuildContext context) {
    // `h-60` on a 390px phone: about 69% of the content width.
    final width = MediaQuery.sizeOf(context).width - 2 * AlifSpacing.pageMargin;
    final height = math.min(width * 0.69, 360.0);
    return Semantics(
      image: true,
      label: '$title، منظر ${index + 1} / $count',
      child: ToyBlockSurface(
        color: AlifColors.surfaceContainerLowest,
        edgeColor: AlifColors.amberOrange,
        borderColor: AlifColors.amberOrange,
        radius: AlifRadius.xl,
        padding: EdgeInsets.zero,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AlifRadius.xl - 2),
          child: SizedBox(
            height: height,
            child: Stack(
              fit: StackFit.expand,
              children: [
                AnimatedSwitcher(
                  duration: AlifMotion.surfaceEnter,
                  child: StoryArt(
                    key: ValueKey(index),
                    asset: image,
                    iconSize: 48,
                  ),
                ),
                Positioned(
                  top: 10,
                  right: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AlifSpacing.gutterSm,
                      vertical: AlifSpacing.gutterXs,
                    ),
                    decoration: BoxDecoration(
                      color: AlifColors.primary,
                      borderRadius: BorderRadius.circular(AlifRadius.full),
                    ),
                    child: Text(
                      '${index + 1} / $count',
                      style: AlifText.labelSm(color: AlifColors.onPrimary)
                          .copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One dot per scene; the current one is a wide yellow pill.
class _SceneDots extends StatelessWidget {
  const _SceneDots({required this.index, required this.count});

  final int index;
  final int count;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: AlifSpacing.gutterXs,
        runSpacing: AlifSpacing.gutterXs,
        children: [
          for (var i = 0; i < count; i++)
            AnimatedContainer(
              duration: AlifMotion.stateChange,
              width: i == index ? 24 : 8,
              height: 8,
              decoration: BoxDecoration(
                color: i == index
                    ? AlifColors.sunnyYellow
                    : AlifColors.surfaceContainerLowest.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(AlifRadius.full),
              ),
            ),
        ],
      ),
    );
  }
}

/// The Urdu text card. Its label says whether the scene is being read
/// aloud or must be read without a voice.
class _SceneText extends StatelessWidget {
  const _SceneText({required this.text, required this.mode});

  final String text;
  final ReadingMode mode;

  @override
  Widget build(BuildContext context) {
    final (label, icon) = switch (mode) {
      ReadingMode.starting ||
      ReadingMode.voice => ('آواز کے ساتھ سنیں', Symbols.volume_up),
      ReadingMode.readingTimer => (
        'اُردو آواز دستیاب نہیں، خود پڑھیں',
        Symbols.volume_off,
      ),
      ReadingMode.muted => ('آواز بند ہے، خود پڑھیں', Symbols.volume_off),
    };
    return ToyBlockCard(
      radius: AlifRadius.xl,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: UrduText(
                  label,
                  size: 11,
                  color: AlifColors.primary,
                  align: TextAlign.left,
                ),
              ),
              const SizedBox(width: AlifSpacing.gutterSm),
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AlifColors.sunnyYellow,
                  shape: BoxShape.circle,
                  border: Border.all(color: AlifColors.amberOrange, width: 2),
                ),
                child: Icon(icon, size: 18, color: AlifColors.primary),
              ),
            ],
          ),
          const SizedBox(height: AlifSpacing.gutterSm),
          Semantics(liveRegion: true, child: UrduText(text, size: 20)),
        ],
      ),
    );
  }
}

/// Story progress bar and the previous / play-pause / next buttons.
///
/// The buttons move between scenes (the design's ±10 s icons are not
/// used, because on-device TTS cannot seek by seconds).
class _NarrationControls extends StatelessWidget {
  const _NarrationControls({required this.reader});

  final StoryReaderController reader;

  @override
  Widget build(BuildContext context) {
    final (playIcon, playLabel) = reader.completed
        ? (Symbols.replay, 'کہانی دوبارہ سنیں')
        : reader.playing
        ? (Symbols.pause, 'روکیں')
        : (Symbols.play_arrow, 'چلائیں');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          label: 'کہانی',
          value: '${(reader.progress * 100).round()}%',
          child: Container(
            height: 12,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: AlifColors.surfaceContainerLowest.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(AlifRadius.full),
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: reader.progress,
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
        const SizedBox(height: AlifSpacing.gutterMd),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            RoundBlockButton(
              icon: Symbols.skip_previous,
              semanticLabel: 'پچھلا منظر',
              onPressed: reader.canGoBack ? reader.previous : null,
            ),
            const SizedBox(width: AlifSpacing.gutterLg),
            RoundBlockButton(
              icon: playIcon,
              semanticLabel: playLabel,
              size: 64,
              iconSize: 36,
              filled: true,
              color: AlifColors.sunnyYellow,
              onPressed: reader.mode == ReadingMode.starting
                  ? null
                  : reader.togglePlay,
            ),
            const SizedBox(width: AlifSpacing.gutterLg),
            RoundBlockButton(
              icon: Symbols.skip_next,
              semanticLabel: 'اگلا منظر',
              onPressed: reader.canGoForward ? reader.next : null,
            ),
          ],
        ),
      ],
    );
  }
}
