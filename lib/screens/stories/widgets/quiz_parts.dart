import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/constants/alif_assets.dart';
import '../../../core/theme/alif_colors.dart';
import '../../../core/theme/alif_spacing.dart';
import '../../../widgets/alif_dialog.dart';
import '../../../widgets/toy_block.dart';
import 'stories_parts.dart';

/// Option badges of the quiz design, in order.
const quizOptionLetters = ['ا', 'ب', 'ج', 'د'];

/// "۱ / ۳": the question counter of the quiz header (`dir="rtl"`).
String quizCounterLabel(int number, int total) =>
    '${urduDigits(number)} / ${urduDigits(total)}';

/// The yellow quiz header (Stitch `alif_story_quiz_1`): back button,
/// "کہانی کا ٹیسٹ" pill, question counter and a thin progress bar.
/// [progress] and [counter] are null while the questions load.
class QuizHeader extends StatelessWidget {
  const QuizHeader({
    super.key,
    required this.onBack,
    this.counter,
    this.progress,
  });

  final VoidCallback onBack;
  final String? counter;
  final double? progress;

  @override
  Widget build(BuildContext context) {
    final value = progress;
    return StoriesHeader(
      onBack: onBack,
      padding: const EdgeInsets.fromLTRB(
        AlifSpacing.pageMargin,
        AlifSpacing.gutterMd,
        AlifSpacing.pageMargin,
        AlifSpacing.gutterMd,
      ),
      pill: const StoriesPill(
        icon: Symbols.quiz,
        iconColor: AlifColors.sunnyYellow,
        label: 'کہانی کا ٹیسٹ',
      ),
      trailing: SizedBox(
        width: 56,
        child: counter == null
            ? null
            : Semantics(
                label: 'سوال $counter',
                child: ExcludeSemantics(
                  child: UrduText(
                    counter!,
                    size: 13,
                    align: TextAlign.center,
                    maxLines: 1,
                  ),
                ),
              ),
      ),
      bottom: ClipRRect(
        borderRadius: BorderRadius.circular(AlifRadius.full),
        child: SizedBox(
          height: 10,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ColoredBox(
                color: AlifColors.surfaceContainerLowest.withValues(alpha: 0.7),
              ),
              if (value != null)
                FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: value.clamp(0.0, 1.0),
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      color: AlifColors.primary,
                      borderRadius: BorderRadius.all(
                        Radius.circular(AlifRadius.full),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The question card: speaker button and the Urdu question (`title-lg`).
class QuizQuestionCard extends StatelessWidget {
  const QuizQuestionCard({
    super.key,
    required this.prompt,
    required this.onSpeak,
  });

  final String prompt;

  /// Reads the question aloud; null when it cannot (no Urdu voice).
  final VoidCallback? onSpeak;

  @override
  Widget build(BuildContext context) {
    // explicitChildNodes keeps the speaker its own button for screen
    // readers instead of merging it into the card.
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: 'سوال',
      child: ToyBlockCard(
        radius: AlifRadius.xl,
        child: Row(
          children: [
            RoundBlockButton(
              icon: Symbols.volume_up,
              semanticLabel: 'سوال سنیں',
              onPressed: onSpeak,
              size: 44,
              iconSize: 24,
              color: AlifColors.sunnyYellow,
            ),
            const SizedBox(width: AlifSpacing.gutterMd),
            Expanded(child: UrduText(prompt, size: 20, height: 1.9)),
          ],
        ),
      ),
    );
  }
}

/// One answer (`rounded-xl border-2 border-amber-orange border-b-4`): a
/// letter badge and the Urdu option. The picked option turns yellow, as in
/// the design, whether right or wrong; the feedback line says which.
class QuizOptionButton extends StatelessWidget {
  const QuizOptionButton({
    super.key,
    required this.letter,
    required this.text,
    required this.selected,
    required this.onTap,
  });

  final String letter;
  final String text;
  final bool selected;

  /// Null once the question is answered (options lock).
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: StoryCardBlock(
        onTap: onTap,
        semanticLabel: '$letter، $text',
        color: selected
            ? AlifColors.sunnyYellow
            : AlifColors.surfaceContainerLowest,
        padding: const EdgeInsets.symmetric(
          horizontal: AlifSpacing.gutterMd,
          vertical: AlifSpacing.gutterSm,
        ),
        child: ExcludeSemantics(
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AlifColors.surfaceContainerLow,
                  shape: BoxShape.circle,
                  border: Border.all(color: AlifColors.amberOrange, width: 2),
                ),
                alignment: Alignment.center,
                child: UrduText(letter, size: 13, height: 1.6),
              ),
              const SizedBox(width: AlifSpacing.gutterSm),
              Expanded(child: UrduText(text, size: 16, height: 1.9)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shows the Test Completed pop-up (Stitch `alif_story_quiz_2`) with the
/// attempt's real first-try score. Like the Story Completed pop-up it has
/// no close button and ignores Back; "آگے بڑھیں" closes it and calls
/// [onContinue] (once, even on a double tap).
Future<void> showQuizCompleteDialog(
  BuildContext context, {
  required int score,
  required int total,
  required bool saved,
  required VoidCallback onContinue,
}) {
  var done = false;
  return showAlifDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => PopScope(
      canPop: false,
      child: QuizCompleteDialog(
        score: score,
        total: total,
        saved: saved,
        onContinue: () {
          if (done) return;
          done = true;
          Navigator.of(dialogContext).pop();
          onContinue();
        },
      ),
    ),
  );
}

/// The pop-up card: one star per question, filled for each question
/// answered right on the first try; the dancing parrot; "شاباش! بہت خوب";
/// "n / N درست جوابات"; and "آگے بڑھیں".
class QuizCompleteDialog extends StatelessWidget {
  const QuizCompleteDialog({
    super.key,
    required this.score,
    required this.total,
    required this.saved,
    required this.onContinue,
  });

  final int score;
  final int total;

  /// False when the attempt could not be stored on the device.
  final bool saved;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final result = '${urduDigits(score)} / ${urduDigits(total)} درست جوابات';
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: AlifSpacing.pageMargin,
          vertical: AlifSpacing.gutterLg,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 384),
          child: Material(
            type: MaterialType.transparency,
            child: Semantics(
              container: true,
              explicitChildNodes: true,
              scopesRoute: true,
              namesRoute: true,
              label: 'شاباش! بہت خوب',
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
                    QuizStars(score: score, total: total),
                    const SizedBox(height: AlifSpacing.gutterMd),
                    const ExcludeSemantics(child: _DancingParrot()),
                    const SizedBox(height: AlifSpacing.gutterMd),
                    const UrduText(
                      'شاباش! بہت خوب',
                      size: 24,
                      align: TextAlign.center,
                    ),
                    // Room for the Nastaliq descenders of the title.
                    const SizedBox(height: AlifSpacing.gutterMd),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AlifSpacing.gutterMd,
                      ),
                      decoration: BoxDecoration(
                        color: AlifColors.sunnyYellow,
                        borderRadius: BorderRadius.circular(AlifRadius.full),
                        border: Border.all(
                          color: AlifColors.amberOrange,
                          width: 2,
                        ),
                      ),
                      child: UrduText(
                        result,
                        size: 16,
                        height: 2.1,
                        align: TextAlign.center,
                      ),
                    ),
                    if (!saved) ...[
                      const SizedBox(height: AlifSpacing.gutterSm),
                      const UrduText(
                        'یہ نتیجہ محفوظ نہیں ہو سکا',
                        size: 13,
                        color: AlifColors.onSurfaceVariant,
                        align: TextAlign.center,
                      ),
                    ],
                    const SizedBox(height: AlifSpacing.gutterMd),
                    StoriesBlockButton(
                      icon: Symbols.check_circle,
                      iconColor: AlifColors.sunnyYellow,
                      label: 'آگے بڑھیں',
                      urdu: true,
                      onPressed: onContinue,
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

/// One star per question; the middle one larger, as in the design
/// (36 / 48 / 36). Filled yellow stars are the first-try score.
class QuizStars extends StatelessWidget {
  const QuizStars({super.key, required this.score, required this.total});

  final int score;
  final int total;

  @override
  Widget build(BuildContext context) {
    final middle = total.isOdd ? total ~/ 2 : -1;
    return Semantics(
      label: '$total میں سے $score ستارے',
      child: ExcludeSemantics(
        child: Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.end,
          spacing: AlifSpacing.gutterSm,
          children: [
            for (var i = 0; i < total; i++)
              Icon(
                Symbols.star,
                size: i == middle ? 48 : 36,
                fill: i < score ? 1 : 0,
                color: i < score
                    ? AlifColors.sunnyYellow
                    : AlifColors.outlineVariant,
              ),
          ],
        ),
      ),
    );
  }
}

/// The mascot in a yellow circle, dancing (`mascotDance`, 1.4 s); still
/// when the device asks for reduced motion.
class _DancingParrot extends StatefulWidget {
  const _DancingParrot();

  @override
  State<_DancingParrot> createState() => _DancingParrotState();
}

class _DancingParrotState extends State<_DancingParrot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _dance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _dance.stop();
    } else if (!_dance.isAnimating) {
      _dance.repeat();
    }
  }

  @override
  void dispose() {
    _dance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 112,
      height: 112,
      padding: const EdgeInsets.all(AlifSpacing.gutterXs),
      decoration: BoxDecoration(
        color: AlifColors.sunnyYellow,
        shape: BoxShape.circle,
        border: Border.all(color: AlifColors.amberOrange, width: 4),
      ),
      child: AnimatedBuilder(
        animation: _dance,
        builder: (context, child) {
          // 0%/100%: tilt left; 25%: hop left; 50%: centre; 75%: hop right.
          final t = _dance.value * 2 * math.pi;
          final hop = -16 * math.sin(t * 2).abs();
          final dx = -8 * math.sin(t);
          final turn = -6 * math.cos(t) * math.pi / 180;
          return Transform.translate(
            offset: Offset(dx, hop),
            child: Transform.rotate(angle: turn, child: child),
          );
        },
        child: Image.asset(AlifAssets.mascotExcited, fit: BoxFit.contain),
      ),
    );
  }
}
