import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:video_player/video_player.dart';

import '../../../core/theme/alif_colors.dart';
import '../../../core/theme/alif_spacing.dart';
import '../../../core/theme/alif_typography.dart';
import '../../../models/stories/story_video.dart';
import '../../../widgets/toy_block.dart';
import 'stories_parts.dart';

/// What the player can show for the current item.
enum PlayerStatus {
  /// The video file is opening.
  loading,

  /// The video is ready (playing, paused or finished).
  ready,

  /// The catalog lists no bundled video for this item yet.
  comingSoon,

  /// The video could not be opened.
  error,
}

/// The 16:9 player of Stitch `alif_story_video_player`: poster or video,
/// a dark scrim, the yellow play/pause button, the seek bar with time, and
/// the volume and fullscreen buttons.
class VideoPlayerPanel extends StatelessWidget {
  const VideoPlayerPanel({
    super.key,
    required this.story,
    required this.controller,
    required this.status,
    required this.muted,
    required this.fullscreen,
    required this.onTogglePlay,
    required this.onRetry,
    required this.onToggleMute,
    required this.onToggleFullscreen,
  });

  final StoryVideo story;
  final VideoPlayerController? controller;
  final PlayerStatus status;
  final bool muted;
  final bool fullscreen;
  final VoidCallback onTogglePlay;
  final VoidCallback onRetry;
  final VoidCallback onToggleMute;
  final VoidCallback onToggleFullscreen;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final ready =
        status == PlayerStatus.ready && c != null && c.value.isInitialized;
    final panel = AspectRatio(
      aspectRatio: 16 / 9,
      child: ready
          ? ValueListenableBuilder<VideoPlayerValue>(
              valueListenable: c,
              builder: (context, value, _) => _build(context, value),
            )
          : _build(context, null),
    );
    return panel;
  }

  Widget _build(BuildContext context, VideoPlayerValue? value) {
    final c = controller;
    final duration = value?.duration ?? story.duration;
    final position = value?.position ?? Duration.zero;
    final progress = duration.inMilliseconds == 0
        ? 0.0
        : (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0);
    final finished = value != null && !value.isPlaying && position >= duration;

    return Stack(
      fit: StackFit.expand,
      children: [
        if (value != null && c != null)
          ColoredBox(
            color: AlifColors.onSurface,
            child: Center(
              child: AspectRatio(
                aspectRatio: value.aspectRatio,
                child: VideoPlayer(c),
              ),
            ),
          )
        else
          StoryArt(asset: story.thumbnail, iconSize: 56),
        // Scrim: from-on-surface/80 via-transparent to-on-surface/20.
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
              colors: [
                AlifColors.onSurface.withValues(alpha: 0.8),
                AlifColors.onSurface.withValues(alpha: 0),
                AlifColors.onSurface.withValues(alpha: 0.2),
              ],
            ),
          ),
        ),
        Center(child: _centre(value, finished)),
        Positioned(
          left: AlifSpacing.gutterMd,
          right: AlifSpacing.gutterMd,
          bottom: AlifSpacing.gutterSm,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _SeekBar(
                progress: progress,
                onSeek: value == null || c == null
                    ? null
                    : (f) => c.seekTo(duration * f),
              ),
              Row(
                children: [
                  Text(
                    '${clockLabel(position)} / ${clockLabel(duration)}',
                    style: AlifText.labelSm(color: AlifColors.onPrimary)
                        .copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                  const Spacer(),
                  _OverlayIconButton(
                    icon: muted ? Symbols.volume_off : Symbols.volume_up,
                    label: 'آواز',
                    onTap: onToggleMute,
                  ),
                  _OverlayIconButton(
                    icon: fullscreen
                        ? Symbols.fullscreen_exit
                        : Symbols.fullscreen,
                    label: 'بڑی اسکرین',
                    onTap: onToggleFullscreen,
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _centre(VideoPlayerValue? value, bool finished) {
    switch (status) {
      case PlayerStatus.loading:
        return const _RoundYellow(
          child: SizedBox.square(
            dimension: 28,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              color: AlifColors.primary,
            ),
          ),
        );
      case PlayerStatus.comingSoon:
        return const _NoticePill(
          icon: Symbols.schedule,
          text: 'یہ ویڈیو جلد آ رہی ہے',
        );
      case PlayerStatus.error:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _RoundYellow(
              onTap: onRetry,
              label: 'دوبارہ کوشش کریں',
              child: const Icon(
                Symbols.refresh,
                size: 36,
                color: AlifColors.primary,
              ),
            ),
            const SizedBox(height: AlifSpacing.gutterSm),
            const _NoticePill(icon: Symbols.error, text: 'ویڈیو نہیں چل سکی'),
          ],
        );
      case PlayerStatus.ready:
        final playing = value?.isPlaying ?? false;
        return _RoundYellow(
          onTap: onTogglePlay,
          label: 'چلائیں یا روکیں',
          child: Icon(
            finished
                ? Symbols.replay
                : playing
                ? Symbols.pause
                : Symbols.play_arrow,
            size: 36,
            color: AlifColors.primary,
            fill: 1,
          ),
        );
    }
  }
}

/// The 64px yellow chunky circle in the middle of the player.
class _RoundYellow extends StatelessWidget {
  const _RoundYellow({required this.child, this.onTap, this.label});

  final Widget child;
  final VoidCallback? onTap;
  final String? label;

  @override
  Widget build(BuildContext context) {
    return PressableToyBlock(
      onTap: onTap,
      semanticLabel: label,
      builder: (context, pressed) => ToyBlockSurface(
        pressed: pressed,
        color: AlifColors.sunnyYellow,
        edgeColor: AlifColors.amberOrange,
        borderColor: AlifColors.amberOrange,
        radius: AlifRadius.full,
        padding: EdgeInsets.zero,
        child: SizedBox.square(dimension: 60, child: Center(child: child)),
      ),
    );
  }
}

/// A short status message over the poster ("coming soon", errors).
class _NoticePill extends StatelessWidget {
  const _NoticePill({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AlifSpacing.gutterMd,
        vertical: AlifSpacing.gutterXs,
      ),
      decoration: BoxDecoration(
        color: AlifColors.sunnyYellow,
        borderRadius: BorderRadius.circular(AlifRadius.full),
        border: Border.all(color: AlifColors.amberOrange, width: 2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 20, color: AlifColors.primary, fill: 1),
          const SizedBox(width: AlifSpacing.gutterXs),
          Flexible(child: UrduText(text, size: 13)),
        ],
      ),
    );
  }
}

/// `h-2 rounded-full bg-white/40` track with a yellow fill; tap or drag
/// to seek once a video is playing.
class _SeekBar extends StatelessWidget {
  const _SeekBar({required this.progress, required this.onSeek});

  final double progress;
  final ValueChanged<double>? onSeek;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        void seek(Offset local) =>
            onSeek?.call((local.dx / width).clamp(0.0, 1.0));
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: onSeek == null ? null : (d) => seek(d.localPosition),
          onHorizontalDragUpdate: onSeek == null
              ? null
              : (d) => seek(d.localPosition),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AlifSpacing.gutterSm),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AlifRadius.full),
              child: SizedBox(
                height: 8,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: ColoredBox(
                        color: AlifColors.onPrimary.withValues(alpha: 0.4),
                      ),
                    ),
                    FractionallySizedBox(
                      widthFactor: progress,
                      heightFactor: 1,
                      child: Container(
                        decoration: BoxDecoration(
                          color: AlifColors.sunnyYellow,
                          borderRadius: BorderRadius.circular(AlifRadius.full),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// White 20px overlay icon with a 40px touch area.
class _OverlayIconButton extends StatelessWidget {
  const _OverlayIconButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox.square(
          dimension: 40,
          child: Icon(icon, size: 20, color: AlifColors.onPrimary),
        ),
      ),
    );
  }
}

/// Like / save chip on the yellow title strip. [dark] is the green "محفوظ"
/// chip; [filled] fills its icon (the toggled state).
class StripChip extends StatelessWidget {
  const StripChip({
    super.key,
    required this.icon,
    required this.label,
    required this.filled,
    required this.onTap,
    this.dark = false,
  });

  final IconData icon;
  final String label;
  final bool filled;
  final bool dark;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final bg = dark ? AlifColors.primary : AlifColors.surfaceContainerLowest;
    final border = dark
        ? AlifColors.onPrimaryContainer
        : AlifColors.amberOrange;
    final iconColor = dark ? AlifColors.sunnyYellow : AlifColors.primary;
    final textColor = dark ? AlifColors.onPrimary : AlifColors.onSurface;
    return Semantics(
      button: true,
      toggled: filled,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AlifSpacing.gutterXs),
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AlifSpacing.gutterSm,
              vertical: 2,
            ),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(AlifRadius.full),
              border: Border.all(color: border, width: 2),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 16, color: iconColor, fill: filled ? 1 : 0),
                const SizedBox(width: AlifSpacing.gutterXs),
                UrduText(label, size: 11, color: textColor),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
