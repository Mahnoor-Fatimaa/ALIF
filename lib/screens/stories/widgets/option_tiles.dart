import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/theme/alif_colors.dart';
import '../../../core/theme/alif_spacing.dart';
import '../../../core/theme/alif_typography.dart';
import '../../../models/stories/story_options.dart';
import 'stories_parts.dart';

/// Create AI Story option tiles (Stitch `alif_create_ai_story`).
///
/// Selected: `bg-sunny-yellow border-white border-b-4`. Unselected:
/// `bg-white border-amber-orange border-b-4`. Both `rounded-xl`.
class OptionTile extends StatelessWidget {
  const OptionTile({
    super.key,
    required this.selected,
    required this.onTap,
    required this.semanticLabel,
    required this.child,
    this.padding = const EdgeInsets.all(AlifSpacing.gutterSm),
  });

  final bool selected;
  final VoidCallback onTap;
  final String semanticLabel;
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: StoryCardBlock(
        onTap: onTap,
        semanticLabel: semanticLabel,
        color: selected
            ? AlifColors.sunnyYellow
            : AlifColors.surfaceContainerLowest,
        borderColor: selected
            ? AlifColors.surfaceContainerLowest
            : AlifColors.amberOrange,
        padding: padding,
        child: ExcludeSemantics(child: child),
      ),
    );
  }
}

/// A row of equally tall tiles (`grid grid-cols-N gap-gutter-sm
/// items-stretch`).
class TileRow extends StatelessWidget {
  const TileRow({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const SizedBox(width: AlifSpacing.gutterSm),
            Expanded(child: children[i]),
          ],
        ],
      ),
    );
  }
}

/// Character tile: round picture over the Urdu name.
class CharacterTile extends StatelessWidget {
  const CharacterTile({
    super.key,
    required this.character,
    required this.selected,
    required this.onTap,
  });

  final StoryCharacter character;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return OptionTile(
      selected: selected,
      onTap: onTap,
      semanticLabel: '${character.urdu}, ${character.english}',
      padding: const EdgeInsets.all(AlifSpacing.gutterXs),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            width: 48,
            height: 48,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: selected
                  ? AlifColors.surfaceContainerLowest
                  : AlifColors.surfaceContainerLow,
              border: selected
                  ? Border.all(color: AlifColors.primary, width: 2)
                  : null,
            ),
            child: StoryArt(asset: character.image, iconSize: 20),
          ),
          const SizedBox(height: AlifSpacing.gutterXs),
          UrduText(
            character.urdu,
            size: 13,
            align: TextAlign.center,
            maxLines: 1,
          ),
        ],
      ),
    );
  }
}

/// Swatch colour for each story colour (`bg-sunny-yellow`, `#006C53`,
/// `bg-cerulean-blue`, `bg-coral-red`).
Color storyColorSwatch(StoryColor color) => switch (color) {
  StoryColor.yellow => AlifColors.sunnyYellow,
  StoryColor.green => AlifColors.primary,
  StoryColor.blue => AlifColors.ceruleanBlue,
  StoryColor.red => AlifColors.coralRed,
};

/// Colour tile: swatch over the Urdu name.
class ColorTile extends StatelessWidget {
  const ColorTile({
    super.key,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final StoryColor color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return OptionTile(
      selected: selected,
      onTap: onTap,
      semanticLabel: '${color.urdu}, ${color.english}',
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: storyColorSwatch(color),
              border: Border.all(
                color: selected
                    ? AlifColors.surfaceContainerLowest
                    : AlifColors.outlineVariant,
                width: 2,
              ),
            ),
          ),
          const SizedBox(height: AlifSpacing.gutterXs),
          UrduText(color.urdu, size: 13, align: TextAlign.center, maxLines: 1),
        ],
      ),
    );
  }
}

/// Theme icons: `explore`, filled `favorite`, `park`, filled `bedtime`.
(IconData, bool) storyThemeIcon(StoryTheme theme) => switch (theme) {
  StoryTheme.adventure => (Symbols.explore, false),
  StoryTheme.friendship => (Symbols.favorite, true),
  StoryTheme.nature => (Symbols.park, false),
  StoryTheme.bedtime => (Symbols.bedtime, true),
};

/// Theme tile: green icon circle, Urdu name and English label.
class ThemeTile extends StatelessWidget {
  const ThemeTile({
    super.key,
    required this.theme,
    required this.selected,
    required this.onTap,
  });

  final StoryTheme theme;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (icon, filled) = storyThemeIcon(theme);
    return OptionTile(
      selected: selected,
      onTap: onTap,
      semanticLabel: '${theme.urdu}, ${theme.english}',
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              color: AlifColors.primary,
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              size: 20,
              color: AlifColors.sunnyYellow,
              fill: filled ? 1 : 0,
            ),
          ),
          const SizedBox(width: AlifSpacing.gutterSm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                UrduText(theme.urdu, maxLines: 1),
                // Room for the Nastaliq tail above the English label.
                const SizedBox(height: AlifSpacing.gutterXs),
                Text(
                  theme.english,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AlifText.labelSm(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
