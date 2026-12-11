import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:video_player/video_player.dart';

import '../../core/theme/alif_colors.dart';
import '../../core/theme/alif_spacing.dart';
import '../../models/stories/story_video.dart';
import '../../services/audio_service.dart';
import '../../services/stories/stories_scope.dart';
import '../../services/stories/story_flags.dart';
import '../../state/session_scope.dart';
import '../../widgets/screen_parts.dart';
import '../../widgets/yellow_header.dart';
import 'widgets/stories_parts.dart';
import 'widgets/story_cards.dart';
import 'widgets/video_player_panel.dart';

/// Story video player (Stitch `alif_story_video_player`, SRS FR16.2).
///
/// Plays the selected library item from the app bundle (offline) and lists
/// the other items under "مزید کہانیاں"; tapping one switches the player
/// in place. Items without a bundled video show "coming soon". Fullscreen
/// turns the phone to landscape (SRS UI-6) until the child leaves it.
class StoryPlayerScreen extends StatefulWidget {
  const StoryPlayerScreen({super.key, required this.storyId});

  /// The library item to open first.
  final String storyId;

  @override
  State<StoryPlayerScreen> createState() => _StoryPlayerScreenState();
}

class _StoryPlayerScreenState extends State<StoryPlayerScreen>
    with WidgetsBindingObserver {
  final _scroll = ScrollController();

  List<StoryVideo>? _items;
  StoryVideo? _current;
  VideoPlayerController? _controller;
  PlayerStatus _status = PlayerStatus.loading;
  bool _muted = false;
  bool _fullscreen = false;
  bool _loadFailed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_items == null && !_loadFailed) {
      _muted = !AudioScope.read(context).soundOn;
      _loadLibrary();
    }
  }

  Future<void> _loadLibrary() async {
    try {
      final items = await StoriesScope.of(context).library.loadAll();
      if (!mounted) return;
      final first =
          items.where((v) => v.id == widget.storyId).firstOrNull ??
          items.firstOrNull;
      setState(() => _items = items);
      if (first != null) await _select(first);
    } catch (_) {
      if (mounted) setState(() => _loadFailed = true);
    }
  }

  /// Shows [story] in the player, disposing of the previous video.
  Future<void> _select(StoryVideo story) async {
    final old = _controller;
    _controller = null;
    await old?.dispose();
    if (!mounted) return;

    setState(() {
      _current = story;
      _status = story.isPlayable
          ? PlayerStatus.loading
          : PlayerStatus.comingSoon;
    });
    if (!story.isPlayable) return;

    final controller = VideoPlayerController.asset(story.videoAsset!);
    _controller = controller;
    try {
      await controller.initialize();
      if (!mounted || _controller != controller) return;
      await controller.setVolume(_muted ? 0 : 1);
      await controller.play();
      setState(() => _status = PlayerStatus.ready);
    } catch (_) {
      if (mounted && _controller == controller) {
        setState(() => _status = PlayerStatus.error);
      }
    }
  }

  void _openFromList(StoryVideo story) {
    if (_scroll.hasClients) {
      _scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
    _select(story);
  }

  void _togglePlay() {
    final c = _controller;
    if (c == null || !c.value.isInitialized) return;
    final v = c.value;
    if (v.isPlaying) {
      c.pause();
    } else {
      if (v.position >= v.duration) c.seekTo(Duration.zero);
      c.play();
    }
  }

  void _toggleMute() {
    setState(() => _muted = !_muted);
    _controller?.setVolume(_muted ? 0 : 1);
  }

  Future<void> _setFullscreen(bool on) async {
    setState(() => _fullscreen = on);
    if (on) {
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    } else {
      await _restoreSystemUi();
    }
  }

  static Future<void> _restoreSystemUi() async {
    // No orientation is locked elsewhere in the app: back to the default.
    await SystemChrome.setPreferredOrientations(const []);
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _controller?.pause();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    _scroll.dispose();
    if (_fullscreen) _restoreSystemUi();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final current = _current;
    final panel = current == null
        ? null
        : VideoPlayerPanel(
            story: current,
            controller: _controller,
            status: _status,
            muted: _muted,
            fullscreen: _fullscreen,
            onTogglePlay: _togglePlay,
            onRetry: () => _select(current),
            onToggleMute: _toggleMute,
            onToggleFullscreen: () => _setFullscreen(!_fullscreen),
          );

    return PopScope(
      canPop: !_fullscreen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _fullscreen) _setFullscreen(false);
      },
      child: _fullscreen && panel != null
          ? Scaffold(
              backgroundColor: AlifColors.onSurface,
              body: Center(child: panel),
            )
          : AlifScaffold(body: _buildPage(current, panel)),
    );
  }

  Widget _buildPage(StoryVideo? current, Widget? panel) {
    if (_loadFailed) {
      return Column(
        children: [
          _PlayerHeader(onBack: () => Navigator.of(context).maybePop()),
          const Padding(
            padding: EdgeInsets.all(AlifSpacing.pageMargin),
            child: StoriesMessageCard(
              icon: Symbols.error,
              message: 'کہانیاں کھُل نہیں سکیں',
            ),
          ),
        ],
      );
    }
    final items = _items;
    if (items == null || current == null || panel == null) {
      return Column(
        children: [
          _PlayerHeader(onBack: () => Navigator.of(context).maybePop()),
          const Expanded(
            child: Center(
              child: CircularProgressIndicator(color: AlifColors.sunnyYellow),
            ),
          ),
        ],
      );
    }
    final others = items.where((v) => v.id != current.id).toList();
    final childId = SessionScope.of(context).selectedChild?.id;

    return Column(
      children: [
        _PlayerHeader(onBack: () => Navigator.of(context).maybePop()),
        Expanded(
          child: ListView(
            controller: _scroll,
            padding: EdgeInsets.zero,
            children: [
              DecoratedBox(
                decoration: const BoxDecoration(
                  color: AlifColors.onSurface,
                  border: Border(
                    bottom: BorderSide(color: AlifColors.amberOrange, width: 4),
                  ),
                ),
                child: panel,
              ),
              _TitleStrip(story: current, childId: childId),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AlifSpacing.pageMargin,
                  vertical: AlifSpacing.gutterMd,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const UrduText(
                      'مزید کہانیاں',
                      size: 24,
                      color: AlifColors.onPrimary,
                    ),
                    const SizedBox(height: AlifSpacing.gutterSm),
                    for (final story in others) ...[
                      MoreStoryRow(
                        story: story,
                        onTap: () => _openFromList(story),
                      ),
                      const SizedBox(height: AlifSpacing.gutterSm),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Compact yellow header: back, "ویڈیو کہانی" pill and a small mascot.
class _PlayerHeader extends StatelessWidget {
  const _PlayerHeader({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Container(
      decoration: const BoxDecoration(
        color: AlifColors.sunnyYellow,
        border: Border(
          bottom: BorderSide(color: AlifColors.amberOrange, width: 4),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        AlifSpacing.pageMargin,
        top + AlifSpacing.gutterSm,
        AlifSpacing.pageMargin,
        AlifSpacing.gutterSm,
      ),
      child: Row(
        children: [
          RoundIconButton.back(onPressed: onBack, semanticLabel: 'واپس جائیں'),
          const Expanded(
            child: Center(
              child: StoriesPill(
                icon: Symbols.smart_display,
                label: 'ویڈیو کہانی',
              ),
            ),
          ),
          const MascotCircle(size: 40),
        ],
      ),
    );
  }
}

/// Yellow strip under the video: like / save chips and the title.
class _TitleStrip extends StatelessWidget {
  const _TitleStrip({required this.story, required this.childId});

  final StoryVideo story;
  final String? childId;

  @override
  Widget build(BuildContext context) {
    final flags = StoriesScope.of(context).flags;
    return ListenableBuilder(
      listenable: flags,
      builder: (context, _) {
        final child = childId;
        bool isSet(StoryFlag f) =>
            child != null && flags.isSet(child, f, story.id);
        VoidCallback? toggle(StoryFlag f) =>
            child == null ? null : () => flags.toggle(child, f, story.id);
        return Container(
          color: AlifColors.sunnyYellow,
          padding: const EdgeInsets.symmetric(
            horizontal: AlifSpacing.pageMargin,
            vertical: AlifSpacing.gutterSm,
          ),
          child: Row(
            children: [
              StripChip(
                icon: Symbols.favorite,
                label: 'پسند',
                filled: isSet(StoryFlag.liked),
                onTap: toggle(StoryFlag.liked),
              ),
              const SizedBox(width: AlifSpacing.gutterSm),
              StripChip(
                icon: Symbols.bookmark,
                label: 'محفوظ',
                filled: isSet(StoryFlag.saved),
                dark: true,
                onTap: toggle(StoryFlag.saved),
              ),
              const SizedBox(width: AlifSpacing.gutterSm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    UrduText(story.title, size: 20, maxLines: 1),
                    UrduMetaText(storyMetaUrdu(story)),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
