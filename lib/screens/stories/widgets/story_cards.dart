import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/theme/alif_colors.dart';
import '../../../core/theme/alif_spacing.dart';
import '../../../core/theme/alif_typography.dart';
import '../../../models/stories/generated_story.dart';
import '../../../models/stories/story_video.dart';
import 'stories_parts.dart';

/// Meta line of a library item: "Story · 3 min" / "کہانی · ۳ منٹ".
String storyMetaEnglish(StoryVideo v) => '${v.kind.english} · ${v.minutes} min';
List<String> storyMetaUrdu(StoryVideo v) => [
  v.kind.urdu,
  '${urduDigits(v.minutes)} منٹ',
];

/// Grid card of a Saved Stories item (Stitch `alif_stories_poems` and
/// `alif_saved_stories`): thumbnail with a bookmark badge, Urdu title and
/// a meta line.
///
/// [urduMeta] picks the Saved Stories layout (play icon + Urdu meta);
/// otherwise the landing layout (English meta) is used.
class StoryGridCard extends StatelessWidget {
  const StoryGridCard({
    super.key,
    required this.story,
    required this.onTap,
    this.urduMeta = false,
  });

  final StoryVideo story;
  final VoidCallback onTap;
  final bool urduMeta;

  @override
  Widget build(BuildContext context) {
    const primary = AlifColors.primary;
    return StoryCardBlock(
      onTap: onTap,
      semanticLabel: story.title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          SizedBox(
            height: 96,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AlifRadius.md),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  StoryArt(asset: story.thumbnail),
                  const Positioned(
                    top: 6,
                    right: 6,
                    child: StoryBookmarkBadge(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AlifSpacing.gutterXs),
          UrduText(story.title, maxLines: 1),
          const SizedBox(height: AlifSpacing.gutterXs),
          if (urduMeta)
            Row(
              children: [
                const Icon(
                  Symbols.play_circle,
                  size: 18,
                  color: primary,
                  fill: 1,
                ),
                const SizedBox(width: AlifSpacing.gutterXs),
                Expanded(
                  child: UrduMetaText(storyMetaUrdu(story), color: primary),
                ),
              ],
            )
          else
            Text(
              storyMetaEnglish(story),
              style: AlifText.labelSm(color: primary),
            ),
        ],
      ),
    );
  }
}

/// Green circle with a filled yellow bookmark, on a card's thumbnail.
class StoryBookmarkBadge extends StatelessWidget {
  const StoryBookmarkBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 24,
      height: 24,
      decoration: const BoxDecoration(
        color: AlifColors.primary,
        shape: BoxShape.circle,
      ),
      child: const Icon(
        Symbols.bookmark,
        size: 14,
        color: AlifColors.sunnyYellow,
        fill: 1,
      ),
    );
  }
}

/// Two-column grid of [StoryGridCard]s whose rows are as tall as their
/// tallest card (`grid-cols-2 items-stretch`).
class StoryGrid extends StatelessWidget {
  const StoryGrid({
    super.key,
    required this.stories,
    required this.onOpen,
    this.urduMeta = false,
    this.gap = AlifSpacing.gutterSm,
  });

  final List<StoryVideo> stories;
  final ValueChanged<StoryVideo> onOpen;
  final bool urduMeta;
  final double gap;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < stories.length; i += 2) {
      Widget cell(int j) => j < stories.length
          ? StoryGridCard(
              story: stories[j],
              urduMeta: urduMeta,
              onTap: () => onOpen(stories[j]),
            )
          : const SizedBox.shrink();
      if (rows.isNotEmpty) rows.add(SizedBox(height: gap));
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: cell(i)),
              SizedBox(width: gap),
              Expanded(child: cell(i + 1)),
            ],
          ),
        ),
      );
    }
    return Column(children: rows);
  }
}

/// "مزید کہانیاں" row on the player (Stitch `alif_story_video_player`):
/// play icon, Urdu title and meta, and a thumbnail with a duration badge.
class MoreStoryRow extends StatelessWidget {
  const MoreStoryRow({super.key, required this.story, required this.onTap});

  final StoryVideo story;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return StoryCardBlock(
      onTap: onTap,
      semanticLabel: story.title,
      child: Row(
        children: [
          const Icon(
            Symbols.play_circle,
            size: 24,
            color: AlifColors.primary,
            fill: 1,
          ),
          const SizedBox(width: AlifSpacing.gutterSm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                UrduText(story.title, maxLines: 1),
                UrduMetaText(storyMetaUrdu(story), color: AlifColors.primary),
              ],
            ),
          ),
          const SizedBox(width: AlifSpacing.gutterSm),
          SizedBox(
            width: 112,
            height: 64,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AlifRadius.md),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  StoryArt(asset: story.thumbnail, iconSize: 24),
                  Positioned(
                    right: 4,
                    bottom: 4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: AlifColors.onSurface.withValues(alpha: 0.8),
                        borderRadius: BorderRadius.circular(AlifRadius.sm),
                      ),
                      child: Text(
                        clockLabel(story.duration),
                        style: AlifText.labelSm(color: AlifColors.onPrimary)
                            .copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// English meta of a created story: "AI Story · 4 scenes", or "Stored
/// Story · 4 scenes" for the FR28.1 fallback (never labelled AI).
String createdStoryMeta(GeneratedStory story) {
  final n = story.scenes.length;
  return '${story.isAi ? 'AI Story' : 'Stored Story'} · $n ${n == 1 ? 'scene' : 'scenes'}';
}

/// AI Stories Bank row (`rounded-xl bg-white border-2 border-amber-orange
/// border-b-4 p-gutter-sm`): picture, title, meta, source pill, play icon.
class StoryBankRow extends StatelessWidget {
  const StoryBankRow({super.key, required this.story, required this.onTap});

  final GeneratedStory story;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final meta = createdStoryMeta(story);
    return StoryCardBlock(
      onTap: onTap,
      semanticLabel: '${story.title}, $meta',
      child: ExcludeSemantics(
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AlifRadius.lg),
              child: SizedBox(
                width: 56,
                height: 56,
                child: StoryArt(asset: story.scenes.first.image, iconSize: 24),
              ),
            ),
            const SizedBox(width: AlifSpacing.gutterSm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  UrduText(story.title, align: TextAlign.left, maxLines: 1),
                  const SizedBox(height: AlifSpacing.gutterXs),
                  Text(
                    meta,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AlifText.labelSm(color: AlifColors.primary),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AlifSpacing.gutterXs),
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
                story.isAi ? 'AI' : 'Stored',
                style: AlifText.labelSm(),
              ),
            ),
            const SizedBox(width: AlifSpacing.gutterXs),
            const Icon(Symbols.play_circle, color: AlifColors.primary, fill: 1),
          ],
        ),
      ),
    );
  }
}

/// When a created story was made, in Urdu, as on the Stitch history cards
/// ("آج", "کل", "۲ دن پہلے", "ہفتہ پہلے"). Counted in calendar days.
String urduRelativeDay(DateTime when, DateTime now) {
  final day = DateTime(when.year, when.month, when.day);
  final today = DateTime(now.year, now.month, now.day);
  final days = today.difference(day).inDays;
  if (days <= 0) return 'آج';
  if (days == 1) return 'کل';
  if (days < 7) return '${urduDigits(days)} دن پہلے';
  if (days < 14) return 'ہفتہ پہلے';
  if (days < 30) return '${urduDigits(days ~/ 7)} ہفتے پہلے';
  if (days < 60) return 'مہینہ پہلے';
  return '${urduDigits(days ~/ 30)} مہینے پہلے';
}

/// Meta line of a history card: the theme of the story's actual content
/// and when the child last made it ("سفر · آج").
List<String> historyMetaUrdu(GeneratedStory story, DateTime now) => [
  story.contentOptions.theme.urdu,
  urduRelativeDay(story.lastRequestedAt, now),
];

/// Card on My Stories (Stitch `alif_ai_story_history`): first-scene
/// picture, Urdu title, play icon and "theme · day". A bookmark badge
/// shows a bookmarked story, and a "تیار کہانی" pill marks the stored
/// FR28.1 fallback so it is never taken for an AI story.
class HistoryStoryCard extends StatelessWidget {
  const HistoryStoryCard({
    super.key,
    required this.story,
    required this.now,
    required this.onTap,
  });

  final GeneratedStory story;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const primary = AlifColors.primary;
    final meta = historyMetaUrdu(story, now);
    return StoryCardBlock(
      onTap: onTap,
      semanticLabel: [
        story.title,
        createdStoryMeta(story),
        ...meta,
        if (story.bookmarked) 'محفوظ',
      ].join(', '),
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            SizedBox(
              height: 96,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AlifRadius.md),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    StoryArt(asset: story.scenes.first.image),
                    if (!story.isAi)
                      const Positioned(top: 6, left: 6, child: _StoredPill()),
                    if (story.bookmarked)
                      const Positioned(
                        top: 6,
                        right: 6,
                        child: StoryBookmarkBadge(),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AlifSpacing.gutterXs),
            UrduText(story.title, maxLines: 1),
            const SizedBox(height: AlifSpacing.gutterXs),
            Row(
              children: [
                const Icon(
                  Symbols.play_circle,
                  size: 18,
                  color: primary,
                  fill: 1,
                ),
                const SizedBox(width: AlifSpacing.gutterXs),
                Expanded(child: UrduMetaText(meta, color: primary)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StoredPill extends StatelessWidget {
  const _StoredPill();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AlifSpacing.gutterSm),
      decoration: BoxDecoration(
        color: AlifColors.sunnyYellow,
        borderRadius: BorderRadius.circular(AlifRadius.full),
        border: Border.all(color: AlifColors.primary, width: 1.5),
      ),
      child: const UrduText('تیار کہانی', size: 11, height: 2.1),
    );
  }
}
