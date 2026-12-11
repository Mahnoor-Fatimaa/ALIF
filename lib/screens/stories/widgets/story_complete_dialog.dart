import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/constants/alif_assets.dart';
import '../../../core/theme/alif_colors.dart';
import '../../../core/theme/alif_spacing.dart';
import '../../../widgets/alif_dialog.dart';
import 'stories_parts.dart';

/// Shows the Story Completed pop-up (Stitch `alif_ai_story_reader_2`). It
/// has no close button and cannot be dismissed with Back; "ٹیسٹ شروع کریں"
/// closes it and calls [onStartTest].
Future<void> showStoryCompleteDialog(
  BuildContext context, {
  required VoidCallback onStartTest,
}) {
  var started = false;
  return showAlifDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => PopScope(
      canPop: false,
      child: StoryCompleteDialog(
        onStartTest: () {
          // A double tap must not pop the reader as well.
          if (started) return;
          started = true;
          Navigator.of(dialogContext).pop();
          onStartTest();
        },
      ),
    ),
  );
}

/// The pop-up card: `max-w-sm rounded-xl bg-white border-4
/// border-amber-orange p-gutter-lg`.
class StoryCompleteDialog extends StatelessWidget {
  const StoryCompleteDialog({super.key, required this.onStartTest});

  final VoidCallback onStartTest;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AlifSpacing.pageMargin),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 384),
          child: Material(
            type: MaterialType.transparency,
            child: Semantics(
              container: true,
              explicitChildNodes: true,
              scopesRoute: true,
              namesRoute: true,
              label: 'شاباش! کہانی مکمل ہو گئی',
              child: Container(
                padding: const EdgeInsets.all(AlifSpacing.gutterLg),
                decoration: BoxDecoration(
                  color: AlifColors.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(AlifRadius.xl),
                  border: Border.all(color: AlifColors.amberOrange, width: 4),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ExcludeSemantics(
                      child: Container(
                        width: 96,
                        height: 96,
                        padding: const EdgeInsets.all(AlifSpacing.gutterXs),
                        decoration: BoxDecoration(
                          color: AlifColors.sunnyYellow,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AlifColors.amberOrange,
                            width: 4,
                          ),
                        ),
                        child: Image.asset(
                          AlifAssets.mascotExcited,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                    const SizedBox(height: AlifSpacing.gutterMd),
                    const UrduText(
                      'شاباش! کہانی مکمل ہو گئی',
                      size: 24,
                      align: TextAlign.center,
                    ),
                    // Room for the Nastaliq descenders of the title.
                    const SizedBox(height: AlifSpacing.gutterMd),
                    const UrduText(
                      'اب کہانی کا آسان ٹیسٹ دیں!',
                      size: 14,
                      color: AlifColors.onSurfaceVariant,
                      align: TextAlign.center,
                    ),
                    const SizedBox(height: AlifSpacing.gutterMd),
                    StoriesBlockButton(
                      icon: Symbols.quiz,
                      iconColor: AlifColors.sunnyYellow,
                      label: 'ٹیسٹ شروع کریں',
                      urdu: true,
                      onPressed: onStartTest,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
