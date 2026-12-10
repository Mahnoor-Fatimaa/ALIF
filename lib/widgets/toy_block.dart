import 'package:flutter/material.dart';

import '../core/theme/alif_colors.dart';
import '../core/theme/alif_spacing.dart';
import '../core/theme/alif_typography.dart';

/// Colour sets for [ToyBlockButton], one per button style used in Stitch.
enum ToyBlockStyle {
  /// Green with a deep-teal edge and white text ("Start Learning", "Login").
  primary(
    fill: AlifColors.primary,
    edge: AlifColors.deepTeal,
    side: null,
    content: AlifColors.onPrimary,
  ),

  /// Sunny yellow with an amber edge ("Save Profile", "Save Avatar", "Done").
  yellow(
    fill: AlifColors.sunnyYellow,
    edge: AlifColors.amberOrange,
    side: AlifColors.amberOrange,
    content: AlifColors.onSurface,
  ),

  /// Light grey with an outline edge ("Cancel" in dialogs).
  neutral(
    fill: AlifColors.surfaceContainer,
    edge: AlifColors.outlineVariant,
    side: AlifColors.outlineVariant,
    content: AlifColors.onSurface,
  ),

  /// White with a dark border ("Sign up with Google").
  white(
    fill: AlifColors.surfaceContainerLowest,
    edge: AlifColors.onSurface,
    side: AlifColors.onSurface,
    content: AlifColors.onSurface,
  ),

  /// Red for destructive actions ("Delete" in the delete dialog).
  danger(
    fill: AlifColors.error,
    edge: AlifColors.coralRed,
    side: AlifColors.coralRed,
    content: AlifColors.onError,
  );

  const ToyBlockStyle({
    required this.fill,
    required this.edge,
    required this.side,
    required this.content,
  });

  final Color fill;

  /// Colour of the thick bottom edge.
  final Color edge;

  /// Colour of the 2px side/top border, or null for none (`border-b-4` only).
  final Color? side;

  final Color content;
}

/// Size presets matching the Stitch paddings.
enum ToyBlockSize {
  /// `px-gutter-lg py-gutter-md`, `text-label-lg` (full-width CTAs).
  large,

  /// `px-gutter-md py-gutter-sm`, `text-label-md` (dialog buttons).
  compact,
}

/// The Stitch "toy-block" button: a rounded block standing on a 4px bottom
/// edge that squashes to 2px and moves down when pressed.
class ToyBlockButton extends StatefulWidget {
  const ToyBlockButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.iconFilled = true,
    this.leading,
    this.style = ToyBlockStyle.primary,
    this.size = ToyBlockSize.large,
    this.expand = true,
    this.busy = false,
    this.semanticLabel,
  });

  final String label;

  /// Null disables the button.
  final VoidCallback? onPressed;

  /// Material Symbols icon shown before the label.
  final IconData? icon;

  /// Filled (`FILL 1`) or outlined icon, as each Stitch button specifies.
  final bool iconFilled;

  /// A custom leading widget (e.g. the Google logo); overrides [icon].
  final Widget? leading;

  final ToyBlockStyle style;
  final ToyBlockSize size;

  /// Stretch to the available width (`w-full`).
  final bool expand;

  /// Shows a small spinner instead of the icon and ignores taps.
  final bool busy;

  final String? semanticLabel;

  @override
  State<ToyBlockButton> createState() => _ToyBlockButtonState();
}

class _ToyBlockButtonState extends State<ToyBlockButton> {
  bool _pressed = false;

  bool get _enabled => widget.onPressed != null && !widget.busy;

  void _setPressed(bool value) {
    if (_pressed != value && mounted) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.style;
    final large = widget.size == ToyBlockSize.large;
    final textStyle = large
        ? AlifText.labelLg(color: s.content)
        : AlifText.labelMd(color: s.content);
    final iconSize = large ? 24.0 : 20.0;

    Widget? lead = widget.leading;
    if (widget.busy) {
      lead = SizedBox.square(
        dimension: iconSize - 4,
        child: CircularProgressIndicator(strokeWidth: 2.5, color: s.content),
      );
    } else if (lead == null && widget.icon != null) {
      lead = Icon(
        widget.icon,
        size: iconSize,
        color: s.content,
        fill: widget.iconFilled ? 1 : 0,
      );
    }

    final content = Row(
      mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (lead != null) ...[lead, const SizedBox(width: AlifSpacing.gutterSm)],
        Flexible(
          child: Text(
            widget.label,
            style: textStyle,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );

    return Semantics(
      button: true,
      enabled: _enabled,
      label: widget.semanticLabel ?? widget.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: _enabled ? (_) => _setPressed(true) : null,
        onTapUp: _enabled ? (_) => _setPressed(false) : null,
        onTapCancel: _enabled ? () => _setPressed(false) : null,
        onTap: _enabled ? widget.onPressed : null,
        child: Opacity(
          opacity: widget.onPressed == null ? 0.5 : 1,
          child: ToyBlockSurface(
            pressed: _pressed,
            color: s.fill,
            edgeColor: s.edge,
            borderColor: s.side,
            radius: AlifRadius.md,
            padding: large
                ? const EdgeInsets.symmetric(
                    horizontal: AlifSpacing.gutterLg,
                    vertical: AlifSpacing.gutterMd,
                  )
                : const EdgeInsets.symmetric(
                    horizontal: AlifSpacing.gutterMd,
                    vertical: AlifSpacing.gutterSm,
                  ),
            child: content,
          ),
        ),
      ),
    );
  }
}

/// The block shape itself: fill, optional 2px border and a thick bottom
/// edge. When [pressed], the edge shrinks to 2px and the block moves down
/// 2px, so the bottom of the block stays in place.
///
/// Used directly for tappable cards (child cards, module cards) and by
/// [ToyBlockButton].
class ToyBlockSurface extends StatelessWidget {
  const ToyBlockSurface({
    super.key,
    required this.child,
    required this.color,
    required this.edgeColor,
    this.borderColor,
    this.borderWidth = AlifDepth.border,
    this.edgeWidth = AlifDepth.edge,
    this.radius = AlifRadius.lg,
    this.padding = const EdgeInsets.all(AlifSpacing.gutterMd),
    this.pressed = false,
  });

  final Widget child;
  final Color color;

  /// Colour of the thick bottom edge.
  final Color edgeColor;

  /// Colour of the thin top/side border; null for no side border.
  final Color? borderColor;
  final double borderWidth;
  final double edgeWidth;
  final double radius;
  final EdgeInsetsGeometry padding;
  final bool pressed;

  @override
  Widget build(BuildContext context) {
    final edge = pressed ? AlifDepth.pressedEdge : edgeWidth;
    final drop = edgeWidth - edge;
    final sideColor = borderColor ?? edgeColor;
    final sideWidth = borderColor == null ? 0.0 : borderWidth;
    // `border-2 border-b-4`: the 2px border already covers part of the
    // bottom edge, so only the remainder is added underneath.
    final underlay = (edge - sideWidth).clamp(0.0, edge);

    // The bottom edge is a hard (unblurred) shadow of the same shape,
    // shifted down. Unlike a layer drawn behind the block, it cannot bleed
    // around the top corners. It takes no layout space, so the margin
    // reserves it; pressing moves space from the bottom margin to the top,
    // keeping the block's footprint constant.
    return AnimatedContainer(
      duration: AlifMotion.stateChange,
      curve: AlifMotion.stateChangeCurve,
      margin: EdgeInsets.only(top: drop, bottom: underlay),
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        border: sideWidth == 0
            ? null
            : Border.all(color: sideColor, width: sideWidth),
        boxShadow: [
          if (underlay > 0)
            BoxShadow(color: edgeColor, offset: Offset(0, underlay)),
        ],
      ),
      child: child,
    );
  }
}

/// A non-tappable Stitch card: `rounded-* border-2 border-b-4`.
class ToyBlockCard extends StatelessWidget {
  const ToyBlockCard({
    super.key,
    required this.child,
    this.color = AlifColors.surfaceContainerLowest,
    this.borderColor = AlifColors.amberOrange,
    this.radius = AlifRadius.lg,
    this.padding = const EdgeInsets.all(AlifSpacing.gutterMd),
  });

  final Widget child;
  final Color color;
  final Color borderColor;
  final double radius;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return ToyBlockSurface(
      color: color,
      edgeColor: borderColor,
      borderColor: borderColor,
      radius: radius,
      padding: padding,
      child: child,
    );
  }
}

/// Makes any [ToyBlockSurface]-based card tappable with the press effect.
class PressableToyBlock extends StatefulWidget {
  const PressableToyBlock({
    super.key,
    required this.builder,
    required this.onTap,
    this.semanticLabel,
  });

  /// Builds the block; pass `pressed` through to [ToyBlockSurface].
  final Widget Function(BuildContext context, bool pressed) builder;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  State<PressableToyBlock> createState() => _PressableToyBlockState();
}

class _PressableToyBlockState extends State<PressableToyBlock> {
  bool _pressed = false;

  void _set(bool v) {
    if (_pressed != v && mounted) setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => _set(true) : null,
        onTapUp: enabled ? (_) => _set(false) : null,
        onTapCancel: enabled ? () => _set(false) : null,
        onTap: widget.onTap,
        child: widget.builder(context, _pressed),
      ),
    );
  }
}
