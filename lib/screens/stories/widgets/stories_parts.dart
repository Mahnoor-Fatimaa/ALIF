import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/constants/alif_assets.dart';
import '../../../core/theme/alif_colors.dart';
import '../../../core/theme/alif_spacing.dart';
import '../../../core/theme/alif_typography.dart';
import '../../../widgets/toy_block.dart';
import '../../../widgets/yellow_header.dart';

/// Shared building blocks of the Module 6 (Stories & Poems) screens, taken
/// from the Stitch exports in `design_reference/alif_*`.

/// Western digits → Urdu (Extended Arabic-Indic) digits: "3" → "۳".
String urduDigits(Object value) {
  const urdu = '۰۱۲۳۴۵۶۷۸۹';
  return value.toString().replaceAllMapped(
    RegExp('[0-9]'),
    (m) => urdu[int.parse(m[0]!)],
  );
}

/// "mm:ss", as in the Stitch player time labels.
String clockLabel(Duration d) {
  final s = d.inSeconds < 0 ? 0 : d.inSeconds;
  final mm = (s ~/ 60).toString().padLeft(2, '0');
  final ss = (s % 60).toString().padLeft(2, '0');
  return '$mm:$ss';
}

/// Right-to-left Urdu text in Noto Nastaliq (`font-urdu`, `dir="rtl"`).
class UrduText extends StatelessWidget {
  const UrduText(
    this.text, {
    super.key,
    this.size = 16,
    this.color = AlifColors.onSurface,
    this.align = TextAlign.right,
    this.maxLines,
    this.weight = FontWeight.w400,
    this.height,
  });

  final String text;
  final double size;
  final Color color;
  final TextAlign align;
  final int? maxLines;
  final FontWeight weight;

  /// Line height for multi-line text (`leading-loose` is 2.0).
  final double? height;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textDirection: TextDirection.rtl,
      textAlign: align,
      maxLines: maxLines,
      overflow: maxLines == null ? null : TextOverflow.ellipsis,
      style: AlifText.urdu(
        size: size,
        color: color,
        weight: weight,
      ).copyWith(height: height),
    );
  }
}

/// An Urdu meta line whose parts are joined by " · " (e.g. "کہانی · ۳ منٹ").
///
/// Nastaliq draws "·" like the Urdu zero "۰", and the bidi algorithm can
/// move it next to a digit ("۳ ·" reads as "۳۰"). The dot is therefore
/// drawn in the Latin font and pinned between right-to-left marks.
class UrduMetaText extends StatelessWidget {
  const UrduMetaText(
    this.parts, {
    super.key,
    this.size = 11,
    this.color = AlifColors.onSurface,
    this.align = TextAlign.right,
    this.maxLines = 1,
  });

  final List<String> parts;
  final double size;
  final Color color;
  final TextAlign align;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    const rlm = '‏';
    final urdu = AlifText.urdu(size: size, color: color);
    final dot = AlifText.labelSm(color: color).copyWith(fontSize: size);
    final spans = <InlineSpan>[];
    for (var i = 0; i < parts.length; i++) {
      if (i > 0) spans.add(TextSpan(text: ' $rlm·$rlm ', style: dot));
      spans.add(TextSpan(text: parts[i], style: urdu));
    }
    return Text.rich(
      TextSpan(children: spans),
      textDirection: TextDirection.rtl,
      textAlign: align,
      maxLines: maxLines,
      overflow: maxLines == null ? null : TextOverflow.ellipsis,
    );
  }
}

/// Green header pill with a filled icon and an Urdu label
/// (`rounded-full bg-primary px-gutter-md py-gutter-xs`).
class StoriesPill extends StatelessWidget {
  const StoriesPill({
    super.key,
    required this.icon,
    required this.label,
    this.iconColor = AlifColors.onPrimary,
  });

  final IconData icon;
  final String label;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AlifSpacing.gutterMd,
        vertical: AlifSpacing.gutterXs,
      ),
      decoration: BoxDecoration(
        color: AlifColors.primary,
        borderRadius: BorderRadius.circular(AlifRadius.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 24, color: iconColor, fill: 1),
          const SizedBox(width: AlifSpacing.gutterXs),
          Flexible(
            child: UrduText(
              label,
              size: 13,
              color: AlifColors.onPrimary,
              maxLines: 1,
            ),
          ),
        ],
      ),
    );
  }
}

/// The parrot mascot in a green circle with a white ring
/// (`rounded-full bg-primary border-2 border-white p-gutter-xs`).
class MascotCircle extends StatelessWidget {
  const MascotCircle({
    super.key,
    this.size = 56,
    this.asset = AlifAssets.mascotWelcoming,
  });

  final double size;
  final String asset;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        padding: const EdgeInsets.all(AlifSpacing.gutterXs),
        decoration: BoxDecoration(
          color: AlifColors.primary,
          shape: BoxShape.circle,
          border: Border.all(
            color: AlifColors.surfaceContainerLowest,
            width: 2,
          ),
        ),
        child: ClipOval(child: Image.asset(asset, fit: BoxFit.contain)),
      ),
    );
  }
}

/// The yellow Stories header: back button, centre pill and an optional
/// second row (title block and mascot).
class StoriesHeader extends StatelessWidget {
  const StoriesHeader({
    super.key,
    required this.onBack,
    required this.pill,
    this.trailing,
    this.bottom,
    this.backLabel = 'واپس جائیں',
    this.padding = const EdgeInsets.fromLTRB(
      AlifSpacing.pageMargin,
      AlifSpacing.gutterMd,
      AlifSpacing.pageMargin,
      AlifSpacing.gutterLg,
    ),
  });

  final VoidCallback onBack;
  final Widget pill;

  /// Right of the pill; a 40px spacer when null (`<div class="w-10">`).
  final Widget? trailing;

  /// Second header row (`pt-gutter-xs`).
  final Widget? bottom;
  final String backLabel;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return YellowHeader(
      padding: padding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              RoundIconButton.back(onPressed: onBack, semanticLabel: backLabel),
              const SizedBox(width: AlifSpacing.gutterSm),
              Expanded(child: Center(child: pill)),
              const SizedBox(width: AlifSpacing.gutterSm),
              trailing ?? const SizedBox(width: 40),
            ],
          ),
          if (bottom != null) ...[
            const SizedBox(height: AlifSpacing.gutterSm + AlifSpacing.gutterXs),
            bottom!,
          ],
        ],
      ),
    );
  }
}

/// White chunky card (`rounded-xl bg-white border-2 border-amber-orange
/// border-b-4`) that presses down when tapped.
class StoryCardBlock extends StatelessWidget {
  const StoryCardBlock({
    super.key,
    required this.child,
    required this.onTap,
    this.semanticLabel,
    this.color = AlifColors.surfaceContainerLowest,
    this.borderColor = AlifColors.amberOrange,
    this.padding = const EdgeInsets.all(AlifSpacing.gutterSm),
    this.radius = AlifRadius.xl,
  });

  final Widget child;
  final VoidCallback? onTap;
  final String? semanticLabel;
  final Color color;
  final Color borderColor;
  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return PressableToyBlock(
      onTap: onTap,
      semanticLabel: semanticLabel,
      builder: (context, pressed) => ToyBlockSurface(
        pressed: pressed,
        color: color,
        edgeColor: borderColor,
        borderColor: borderColor,
        radius: radius,
        padding: padding,
        child: child,
      ),
    );
  }
}

/// "See All" chip (`rounded-full bg-sunny-yellow border-2
/// border-amber-orange text-label-sm` with an arrow).
class SeeAllChip extends StatelessWidget {
  const SeeAllChip({super.key, required this.onTap, this.label = 'See All'});

  final VoidCallback onTap;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        // Pads the small chip up to a 48dp touch target (USE-2).
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AlifSpacing.gutterSm),
          child: Container(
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
                Text(label, style: AlifText.labelSm()),
                const SizedBox(width: AlifSpacing.gutterXs),
                const Icon(Symbols.arrow_forward, size: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Story artwork from `assets/images/stories/`. Shows a neutral
/// placeholder while the artwork file has not been added yet (see the
/// README in that folder), never a different illustration.
class StoryArt extends StatelessWidget {
  const StoryArt({
    super.key,
    required this.asset,
    this.fit = BoxFit.cover,
    this.iconSize = 32,
  });

  final String? asset;
  final BoxFit fit;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final placeholder = ColoredBox(
      color: AlifColors.surfaceContainerLow,
      child: Center(
        child: Icon(
          Symbols.auto_stories,
          size: iconSize,
          color: AlifColors.outlineVariant,
        ),
      ),
    );
    final path = asset;
    if (path == null) return placeholder;
    return Image.asset(
      path,
      fit: fit,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (_, _, _) => placeholder,
    );
  }
}

/// A white card with an Urdu message, for empty lists and load errors.
class StoriesMessageCard extends StatelessWidget {
  const StoriesMessageCard({
    super.key,
    required this.icon,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return ToyBlockCard(
      radius: AlifRadius.xl,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 40, color: AlifColors.primary, fill: 1),
          const SizedBox(height: AlifSpacing.gutterSm),
          UrduText(message, align: TextAlign.center),
          if (action != null) ...[
            const SizedBox(height: AlifSpacing.gutterMd),
            action!,
          ],
        ],
      ),
    );
  }
}

/// Colours of a [StoriesBlockButton].
enum StoriesButtonStyle {
  /// `bg-primary border-on-primary-container`, white label, yellow icon.
  green,

  /// `bg-sunny-yellow border-amber-orange`, dark label, green icon.
  yellow,
}

/// The wide chunky button of the Stories screens (`rounded-md border-2
/// border-b-4 py-gutter-sm`), e.g. "Create AI Story", "Generate AI Story"
/// and "ٹیسٹ شروع کریں".
class StoriesBlockButton extends StatelessWidget {
  const StoriesBlockButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.style = StoriesButtonStyle.green,
    this.urdu = false,
    this.iconColor,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final StoriesButtonStyle style;

  /// Draws [label] in Nastaliq, right to left.
  final bool urdu;

  /// Defaults to white on green and green on yellow.
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final green = style == StoriesButtonStyle.green;
    // Disabled: a flat, solid pale block with a muted label, so "not yet"
    // reads clearly on the green page (no see-through olive yellow).
    final fill = !enabled
        ? AlifColors.surfaceContainerHigh
        : green
        ? AlifColors.primary
        : AlifColors.sunnyYellow;
    final edge = !enabled
        ? AlifColors.outlineVariant
        : green
        ? AlifColors.onPrimaryContainer
        : AlifColors.amberOrange;
    final text = !enabled
        ? AlifColors.onSurfaceVariant
        : green
        ? AlifColors.onPrimary
        : AlifColors.onSurface;
    final iconTint = !enabled
        ? AlifColors.outline
        : iconColor ?? (green ? AlifColors.onPrimary : AlifColors.primary);
    return PressableToyBlock(
      onTap: onPressed,
      semanticLabel: label,
      builder: (context, pressed) => ToyBlockSurface(
        pressed: pressed || !enabled,
        color: fill,
        edgeColor: edge,
        borderColor: edge,
        radius: AlifRadius.md,
        padding: const EdgeInsets.symmetric(
          horizontal: AlifSpacing.gutterLg,
          vertical: AlifSpacing.gutterSm,
        ),
        child: ExcludeSemantics(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: iconTint, fill: 1),
              const SizedBox(width: AlifSpacing.gutterSm),
              Flexible(
                child: urdu
                    ? UrduText(
                        label,
                        size: 15,
                        color: text,
                        align: TextAlign.center,
                      )
                    : Text(
                        label,
                        textAlign: TextAlign.center,
                        style: AlifText.labelLg(color: text),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A round chunky button (`rounded-full border-2 border-amber-orange
/// border-b-4`), as in the reader's narration controls.
class RoundBlockButton extends StatelessWidget {
  const RoundBlockButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.semanticLabel,
    this.size = 56,
    this.iconSize = 28,
    this.color = AlifColors.surfaceContainerLowest,
    this.filled = false,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String semanticLabel;
  final double size;
  final double iconSize;
  final Color color;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return PressableToyBlock(
      onTap: onPressed,
      semanticLabel: semanticLabel,
      builder: (context, pressed) => SizedBox(
        width: size,
        height: size + AlifDepth.edge - AlifDepth.border,
        child: ToyBlockSurface(
          pressed: pressed,
          color: color,
          edgeColor: AlifColors.amberOrange,
          borderColor: AlifColors.amberOrange,
          radius: AlifRadius.full,
          padding: EdgeInsets.zero,
          child: Center(
            child: Icon(
              icon,
              size: iconSize,
              fill: filled ? 1 : 0,
              color: enabled
                  ? AlifColors.primary
                  : AlifColors.primary.withValues(alpha: 0.35),
            ),
          ),
        ),
      ),
    );
  }
}
