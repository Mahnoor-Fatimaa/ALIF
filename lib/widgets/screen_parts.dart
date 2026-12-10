import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../core/theme/alif_colors.dart';
import '../core/theme/alif_spacing.dart';
import '../core/theme/alif_typography.dart';
import 'toy_block.dart';
import 'urdu_letter_backdrop.dart';
import 'yellow_header.dart';

/// The round back button, shown only when there is a screen to go back
/// to. Otherwise a 40px spacer keeps the header layout identical.
class MaybeBackButton extends StatelessWidget {
  const MaybeBackButton({
    super.key,
    this.borderColor = AlifColors.amberOrange,
    this.semanticLabel = 'Back',
    this.onPressed,
  });

  /// Amber on yellow headers, sunny yellow on green screens.
  final Color borderColor;
  final String semanticLabel;

  /// Overrides the default `Navigator.maybePop`.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final canPop = ModalRoute.of(context)?.canPop ?? false;
    if (!canPop && onPressed == null) {
      return const SizedBox(width: 40, height: 40);
    }
    return RoundIconButton.back(
      borderColor: borderColor,
      semanticLabel: semanticLabel,
      onPressed: onPressed ?? () => Navigator.maybePop(context),
    );
  }
}

/// Lets a screen fill the viewport like the Stitch `min-h-screen` layouts
/// (so `Expanded`/`Spacer` work) while still scrolling when the keyboard
/// or a small phone needs it.
class FillScrollView extends StatelessWidget {
  const FillScrollView({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: IntrinsicHeight(child: child),
        ),
      ),
    );
  }
}

/// The yellow "3 / 5 Profiles" pill.
class CountPill extends StatelessWidget {
  const CountPill({super.key, required this.count, required this.max});

  final int count;
  final int max;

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
      ),
      child: Text(
        '$count / $max Profiles',
        style: AlifText.labelMd().copyWith(
          fontFeatures: const [ui.FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

/// A screen title with a trailing widget (e.g. "Choose a Child" + pill).
class TitleRow extends StatelessWidget {
  const TitleRow({super.key, required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: AlifText.headlineLgMobile(color: AlifColors.onPrimary),
            ),
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: AlifSpacing.gutterSm),
          trailing!,
        ],
      ],
    );
  }
}

/// The white parent card in yellow headers: green shield badge, title,
/// subtitle and optional action chips (Manage, Log out).
class ParentBanner extends StatelessWidget {
  const ParentBanner({
    super.key,
    required this.title,
    required this.subtitle,
    this.actions = const [],
  });

  final String title;
  final String subtitle;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final identity = Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: const BoxDecoration(
            color: AlifColors.primary,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Symbols.shield_person,
            color: AlifColors.onPrimary,
            fill: 1,
          ),
        ),
        const SizedBox(width: AlifSpacing.gutterSm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AlifText.titleMd(),
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                subtitle,
                style: AlifText.labelSm(color: AlifColors.onSurfaceVariant),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        // One chip fits beside the name, as in the design.
        if (actions.length == 1) ...[
          const SizedBox(width: AlifSpacing.gutterXs),
          actions.single,
        ],
      ],
    );
    return ToyBlockCard(
      child: actions.length <= 1
          ? identity
          // Two chips (parent area: Manage + Log out) go on their own row
          // so the parent's name stays readable.
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                identity,
                const SizedBox(height: AlifSpacing.gutterSm),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: AlifSpacing.gutterXs,
                  runSpacing: AlifSpacing.gutterXs,
                  children: actions,
                ),
              ],
            ),
    );
  }
}

/// Small grey chip in the parent banner ("Manage", "Log out"):
/// `rounded-md bg-surface-container border border-outline-variant`.
class BannerChip extends StatelessWidget {
  const BannerChip({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: AlifColors.surfaceContainer,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AlifRadius.md),
          side: const BorderSide(color: AlifColors.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          hoverColor: AlifColors.surfaceContainerHigh,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AlifSpacing.gutterSm,
              vertical: AlifSpacing.gutterXs,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 20, color: AlifColors.onSurface),
                const SizedBox(width: AlifSpacing.gutterXs),
                Text(label, style: AlifText.labelSm()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Small pill in headers ("New Learner", "Grown-Ups Only").
class HeaderPill extends StatelessWidget {
  const HeaderPill({
    super.key,
    required this.icon,
    required this.label,
    required this.background,
    required this.foreground,
    this.borderColor,
  });

  final IconData icon;
  final String label;
  final Color background;
  final Color foreground;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AlifSpacing.gutterMd,
        vertical: AlifSpacing.gutterXs,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AlifRadius.full),
        border: borderColor == null
            ? null
            : Border.all(color: borderColor!, width: 2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 24, color: foreground),
          const SizedBox(width: AlifSpacing.gutterXs),
          Text(label, style: AlifText.labelMd(color: foreground)),
        ],
      ),
    );
  }
}

/// Field label on green cards (`text-label-md text-on-primary`).
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key, this.color = AlifColors.onPrimary});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AlifSpacing.gutterXs),
    child: Text(text, style: AlifText.labelMd(color: color)),
  );
}

/// The deep-green form card used on Child Profile, Edit and Avatar screens:
/// `rounded-xl bg-on-primary-container border-2 border-jungle-teal border-b-4`.
class DeepGreenCard extends StatelessWidget {
  const DeepGreenCard({
    super.key,
    required this.child,
    this.color = AlifColors.onPrimaryContainer,
    this.padding = const EdgeInsets.all(AlifSpacing.gutterMd),
  });

  final Widget child;
  final Color color;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => ToyBlockCard(
    color: color,
    borderColor: AlifColors.jungleTeal,
    radius: AlifRadius.xl,
    padding: padding,
    child: child,
  );
}

/// "No child profiles yet" (Manage Children empty state, also used on an
/// empty Choose a Child screen).
class NoChildrenState extends StatelessWidget {
  const NoChildrenState({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AlifSpacing.gutterLg),
      decoration: BoxDecoration(
        color: AlifColors.onPrimaryContainer,
        borderRadius: BorderRadius.circular(AlifRadius.xl),
        border: Border.all(color: AlifColors.jungleTeal, width: 2),
      ),
      child: Column(
        children: [
          const Icon(
            Symbols.child_care,
            color: AlifColors.sunnyYellow,
            size: 36,
          ),
          const SizedBox(height: AlifSpacing.gutterSm),
          Text(
            'No child profiles yet',
            style: AlifText.titleMd(color: AlifColors.onPrimary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AlifSpacing.gutterSm),
          Text(
            'Add a child profile to start learning Urdu.',
            style: AlifText.bodyMd(color: AlifColors.onPrimary),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

/// Moves its child down 2px while pressed (`active:translate-y-0.5`).
class PressDown extends StatefulWidget {
  const PressDown({
    super.key,
    required this.child,
    required this.onTap,
    this.semanticLabel,
  });

  final Widget child;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  State<PressDown> createState() => _PressDownState();
}

class _PressDownState extends State<PressDown> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v && mounted) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.semanticLabel,
      excludeSemantics: widget.semanticLabel != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => _set(true) : null,
        onTapUp: enabled ? (_) => _set(false) : null,
        onTapCancel: enabled ? () => _set(false) : null,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: AlifMotion.stateChange,
          curve: AlifMotion.stateChangeCurve,
          transform: Matrix4.translationValues(0, _down ? 2 : 0, 0),
          child: widget.child,
        ),
      ),
    );
  }
}

/// A rounded rectangle with a dashed border (the "Add Child" card and the
/// "Custom" avatar tile).
class DashedBorder extends StatelessWidget {
  const DashedBorder({
    super.key,
    required this.child,
    required this.color,
    this.radius = AlifRadius.xl,
    this.strokeWidth = 2,
    this.circle = false,
  });

  final Widget child;
  final Color color;
  final double radius;
  final double strokeWidth;
  final bool circle;

  @override
  Widget build(BuildContext context) => CustomPaint(
    foregroundPainter: _DashedPainter(
      color: color,
      radius: radius,
      strokeWidth: strokeWidth,
      circle: circle,
    ),
    child: child,
  );
}

class _DashedPainter extends CustomPainter {
  _DashedPainter({
    required this.color,
    required this.radius,
    required this.strokeWidth,
    required this.circle,
  });

  final Color color;
  final double radius;
  final double strokeWidth;
  final bool circle;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(strokeWidth / 2);
    final path = circle
        ? (Path()..addOval(rect))
        : (Path()
            ..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius))));
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    // Browsers draw `border-dashed` with dashes ~3× the border width.
    final dash = strokeWidth * 3;
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(metric.extractPath(d, d + dash), paint);
        d += dash * 2;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedPainter old) =>
      old.color != color ||
      old.radius != radius ||
      old.strokeWidth != strokeWidth ||
      old.circle != circle;
}

/// Page shell for every Stitch screen: background colour, status-bar icon
/// colour, optional floating-letters backdrop and bottom bar.
class AlifScaffold extends StatelessWidget {
  const AlifScaffold({
    super.key,
    required this.body,
    this.background = AlifColors.primary,
    this.darkStatusIcons = true,
    this.backdrop = false,
    this.bottomBar,
    this.safeTop = false,
  });

  final Widget body;
  final Color background;

  /// Dark icons over the yellow header/background; light over green.
  final bool darkStatusIcons;

  /// Shows the floating Urdu letters behind the content.
  final bool backdrop;
  final Widget? bottomBar;

  /// Pad the body below the status bar (screens without a yellow header).
  final bool safeTop;

  @override
  Widget build(BuildContext context) {
    final style = darkStatusIcons
        ? SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent)
        : SystemUiOverlayStyle.light.copyWith(
            statusBarColor: Colors.transparent,
          );
    Widget content = body;
    if (safeTop) content = SafeArea(bottom: false, child: content);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: style,
      child: Scaffold(
        backgroundColor: background,
        bottomNavigationBar: bottomBar,
        body: backdrop
            ? Stack(
                children: [
                  const Positioned.fill(child: UrduLetterBackdrop()),
                  Positioned.fill(child: content),
                ],
              )
            : content,
      ),
    );
  }
}
