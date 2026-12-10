import 'package:flutter/material.dart';

import '../core/theme/alif_colors.dart';
import '../core/theme/alif_spacing.dart';

/// The sunny-yellow header used across Stitch screens:
/// `bg-sunny-yellow border-b-4 border-amber-orange rounded-b-xl`.
///
/// Extends under the status bar and pads its content below it.
class YellowHeader extends StatelessWidget {
  const YellowHeader({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(
      AlifSpacing.pageMargin,
      AlifSpacing.gutterMd,
      AlifSpacing.pageMargin,
      AlifSpacing.gutterLg,
    ),
  });

  final Widget child;

  /// Padding inside the header, below the status bar.
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: AlifColors.sunnyYellow,
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(AlifRadius.xl),
        ),
        border: Border(
          bottom: BorderSide(color: AlifColors.amberOrange, width: 4),
        ),
      ),
      padding: padding.copyWith(top: padding.top + top),
      child: child,
    );
  }
}

/// The 40px round icon button from Stitch headers (back arrow, lock):
/// white circle with a 2px border.
class RoundIconButton extends StatelessWidget {
  const RoundIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.semanticLabel,
    this.iconColor = AlifColors.onSurface,
    this.borderColor = AlifColors.amberOrange,
    this.background = AlifColors.surfaceContainerLowest,
    this.size = 40,
  });

  /// Back button with the arrow used on every Stitch screen.
  const RoundIconButton.back({
    super.key,
    required this.onPressed,
    this.semanticLabel = 'Back',
    this.borderColor = AlifColors.amberOrange,
    this.iconColor = AlifColors.onSurface,
    this.background = AlifColors.surfaceContainerLowest,
    this.size = 40,
  }) : icon = Icons.arrow_back;

  final IconData icon;
  final VoidCallback? onPressed;
  final String semanticLabel;
  final Color iconColor;
  final Color borderColor;
  final Color background;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: Tooltip(
        message: semanticLabel,
        child: Material(
          color: background,
          shape: CircleBorder(side: BorderSide(color: borderColor, width: 2)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            hoverColor: AlifColors.surfaceContainerLow,
            child: SizedBox.square(
              dimension: size,
              child: Icon(icon, size: 24, color: iconColor),
            ),
          ),
        ),
      ),
    );
  }
}
