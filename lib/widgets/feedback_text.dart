import 'package:flutter/material.dart';

import '../core/theme/alif_colors.dart';
import '../core/theme/alif_spacing.dart';
import '../core/theme/alif_typography.dart';

/// The inline status line Stitch shows under forms and grids, e.g.
/// "Opening Phonics..." or "Sarah's profile was removed.":
/// centred `text-label-md`, sunny yellow on green screens.
///
/// Hidden when [message] is null; fades between messages.
class FeedbackText extends StatelessWidget {
  const FeedbackText(
    this.message, {
    super.key,
    this.color = AlifColors.sunnyYellow,
  });

  final String? message;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: AlifMotion.surfaceEnter,
      switchInCurve: AlifMotion.surfaceEnterCurve,
      switchOutCurve: AlifMotion.surfaceExitCurve,
      child: message == null
          ? const SizedBox(width: double.infinity)
          : Semantics(
              liveRegion: true,
              child: Text(
                message!,
                key: ValueKey(message),
                textAlign: TextAlign.center,
                style: AlifText.labelMd(color: color),
              ),
            ),
    );
  }
}

/// A short floating message for actions that leave the screen unchanged
/// ("Coming soon" taps). Uses the themed snack bar: deep green with a
/// yellow border.
void showAlifToast(BuildContext context, String message) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message, textAlign: TextAlign.center),
        duration: const Duration(seconds: 2),
        margin: const EdgeInsets.fromLTRB(
          AlifSpacing.pageMargin,
          0,
          AlifSpacing.pageMargin,
          AlifSpacing.gutterMd,
        ),
      ),
    );
}
