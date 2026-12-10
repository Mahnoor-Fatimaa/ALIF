import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../core/theme/alif_colors.dart';
import '../core/theme/alif_spacing.dart';
import '../core/theme/alif_typography.dart';
import 'toy_block.dart';

/// Shows a Stitch-style modal: dimmed (and optionally blurred) backdrop
/// with a white card that has an amber toy-block border.
///
/// * Save / success dialogs (screens 12, 13): `bg-on-background/40` plus
///   `backdrop-blur-sm` → defaults.
/// * Delete dialog (screen 14): `bg-on-background/60`, no blur →
///   `blur: false, barrierOpacity: 0.6`.
Future<T?> showAlifDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool blur = true,
  double barrierOpacity = 0.4,
  bool barrierDismissible = true,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.transparent, // drawn below, together with the blur
    transitionDuration: AlifMotion.surfaceEnter,
    pageBuilder: (context, _, _) => builder(context),
    transitionBuilder: (context, animation, _, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: AlifMotion.surfaceEnterCurve,
        reverseCurve: AlifMotion.surfaceExitCurve,
      );
      return Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: FadeTransition(
                opacity: curved,
                child: blur
                    ? BackdropFilter(
                        filter: ui.ImageFilter.blur(sigmaX: 4, sigmaY: 4),
                        child: ColoredBox(
                          color: AlifColors.onBackground
                              .withValues(alpha: barrierOpacity),
                        ),
                      )
                    : ColoredBox(
                        color: AlifColors.onBackground
                            .withValues(alpha: barrierOpacity),
                      ),
              ),
            ),
          ),
          FadeTransition(
            opacity: curved,
            child: ScaleTransition(
              scale: Tween(begin: 0.94, end: 1.0).animate(curved),
              child: child,
            ),
          ),
        ],
      );
    },
  );
}

/// The dialog card: `max-w-sm rounded-xl border-2 border-amber-orange
/// border-b-4 p-gutter-lg`, centred with page margins.
class AlifDialogCard extends StatelessWidget {
  const AlifDialogCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AlifSpacing.pageMargin),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 384),
          child: Material(
            type: MaterialType.transparency,
            child: ToyBlockCard(
              radius: AlifRadius.xl,
              padding: const EdgeInsets.all(AlifSpacing.gutterLg),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// The centred layout of the save and success dialogs: round icon badge,
/// title, message and a row of buttons.
class AlifMessageDialog extends StatelessWidget {
  const AlifMessageDialog({
    super.key,
    required this.badge,
    required this.title,
    required this.message,
    required this.actions,
  });

  final Widget badge;
  final String title;
  final String message;

  /// One button fills the width; two sit side by side (`grid-cols-2`).
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return AlifDialogCard(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          badge,
          const SizedBox(height: AlifSpacing.gutterMd),
          Semantics(
            header: true,
            child: Text(
              title,
              style: AlifText.titleLg(),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: AlifSpacing.gutterXs),
          Text(
            message,
            style: AlifText.bodyMd(color: AlifColors.onSurfaceVariant),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AlifSpacing.gutterMd),
          _ActionRow(actions: actions),
        ],
      ),
    );
  }
}

/// The delete-style layout: icon and title in a row, left-aligned text.
class AlifConfirmDialog extends StatelessWidget {
  const AlifConfirmDialog({
    super.key,
    required this.icon,
    required this.iconBackground,
    required this.iconColor,
    required this.title,
    required this.message,
    required this.actions,
  });

  final IconData icon;
  final Color iconBackground;
  final Color iconColor;
  final String title;
  final String message;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return AlifDialogCard(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: iconBackground,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: iconColor, size: 24),
              ),
              const SizedBox(width: AlifSpacing.gutterSm),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(title, style: AlifText.titleLg()),
                ),
              ),
            ],
          ),
          const SizedBox(height: AlifSpacing.gutterMd),
          Text(
            message,
            style: AlifText.bodyMd(color: AlifColors.onSurfaceVariant),
          ),
          const SizedBox(height: AlifSpacing.gutterMd),
          _ActionRow(actions: actions),
        ],
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({required this.actions});

  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    if (actions.length == 1) return actions.single;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final (i, a) in actions.indexed) ...[
          if (i > 0) const SizedBox(width: AlifSpacing.gutterSm),
          Expanded(child: a),
        ],
      ],
    );
  }
}

/// Round icon badge at the top of message dialogs.
///
/// * Save (screen 12): 56px, yellow fill, amber 2px border, green icon.
/// * Success (screen 13): 64px, green fill, yellow 4px border, yellow icon.
class DialogBadge extends StatelessWidget {
  const DialogBadge({
    super.key,
    required this.icon,
    required this.fill,
    required this.borderColor,
    required this.iconColor,
    this.size = 56,
    this.borderWidth = 2,
    this.iconSize = 28,
  });

  const DialogBadge.save({super.key, required this.icon})
      : fill = AlifColors.sunnyYellow,
        borderColor = AlifColors.amberOrange,
        iconColor = AlifColors.primary,
        size = 56,
        borderWidth = 2,
        iconSize = 28;

  const DialogBadge.success({super.key, required this.icon})
      : fill = AlifColors.primary,
        borderColor = AlifColors.sunnyYellow,
        iconColor = AlifColors.sunnyYellow,
        size = 64,
        borderWidth = 4,
        iconSize = 34;

  final IconData icon;
  final Color fill;
  final Color borderColor;
  final Color iconColor;
  final double size;
  final double borderWidth;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: fill,
        shape: BoxShape.circle,
        border: Border.all(color: borderColor, width: borderWidth),
      ),
      child: Icon(icon, color: iconColor, size: iconSize, fill: 1),
    );
  }
}
