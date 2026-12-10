import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/alif_colors.dart';
import '../../core/theme/alif_spacing.dart';
import '../../core/theme/alif_typography.dart';
import '../../state/session_scope.dart';
import '../../widgets/poppy_eyes.dart';
import '../../widgets/screen_parts.dart';
import '../../widgets/toy_block.dart';

/// A grown-up arithmetic question, e.g. "8 × 7 = ?".
class GateQuestion {
  const GateQuestion(this.text, this.answer);

  final String text;
  final int answer;

  /// The four questions from the Stitch design.
  static const designPool = [
    GateQuestion('8 × 7 = ?', 56),
    GateQuestion('9 × 6 = ?', 54),
    GateQuestion('14 + 19 = ?', 33),
    GateQuestion('7 × 9 = ?', 63),
  ];

  /// A question of the same difficulty as the design's: a times table from
  /// 6 to 9, or adding two numbers from 11 to 19 (with a carry).
  static GateQuestion random(Random rng) {
    if (rng.nextBool()) {
      final a = 6 + rng.nextInt(4);
      final b = 6 + rng.nextInt(4);
      return GateQuestion('$a × $b = ?', a * b);
    }
    int a, b;
    do {
      a = 11 + rng.nextInt(9);
      b = 11 + rng.nextInt(9);
    } while ((a % 10) + (b % 10) < 10);
    return GateQuestion('$a + $b = ?', a + b);
  }
}

/// Screen 9 — Parental Gate ("Grown-Ups Only").
///
/// Solving the question turns on parent mode and continues to the screen
/// that asked for it ([GateArgs.next]): the parent area (10) from the Kids
/// Home lock, or Add Child (11) / Manage Children (14) from screen 6.
/// Back returns to where the gate was opened.
class ParentalGateScreen extends StatefulWidget {
  const ParentalGateScreen({super.key, required this.args, this.random});

  final GateArgs args;

  /// For tests; defaults to a secure random source.
  final Random? random;

  @override
  State<ParentalGateScreen> createState() => _ParentalGateScreenState();
}

class _ParentalGateScreenState extends State<ParentalGateScreen> {
  late final Random _rng = widget.random ?? Random.secure();
  late GateQuestion _question =
      GateQuestion.designPool[_rng.nextInt(GateQuestion.designPool.length)];
  final _answer = TextEditingController();
  final _focus = FocusNode();
  String? _error;

  @override
  void dispose() {
    _answer.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _newQuestion() {
    GateQuestion next;
    do {
      next = GateQuestion.random(_rng);
    } while (next.text == _question.text);
    setState(() {
      _question = next;
      _answer.clear();
      _error = null;
    });
  }

  void _check() {
    final value = int.tryParse(_answer.text.trim());
    if (value != _question.answer) {
      setState(
        () => _error = 'Not quite — try again or tap New for another question.',
      );
      return;
    }
    FocusScope.of(context).unfocus();
    SessionScope.read(context).unlockParentMode();
    Navigator.of(context).pushReplacementNamed(
      widget.args.next,
      arguments: widget.args.nextArguments,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlifScaffold(
      darkStatusIcons: false,
      safeTop: true,
      body: SafeArea(
        top: false,
        child: FillScrollView(
          child: Padding(
            padding: const EdgeInsets.all(AlifSpacing.pageMargin),
            child: Column(
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.only(top: AlifSpacing.gutterSm),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: const [
                      MaybeBackButton(borderColor: AlifColors.sunnyYellow),
                      HeaderPill(
                        icon: Symbols.lock,
                        label: 'Grown-Ups Only',
                        background: AlifColors.sunnyYellow,
                        foreground: AlifColors.onSurface,
                        borderColor: AlifColors.amberOrange,
                      ),
                      SizedBox(width: 40),
                    ],
                  ),
                ),
                const SizedBox(height: AlifSpacing.gutterSm),
                const PoppyEyes.thinking(),
                const SizedBox(height: AlifSpacing.gutterSm),
                Semantics(
                  header: true,
                  child: Text(
                    'Quick Parent Check',
                    style: AlifText.headlineLgMobile(color: AlifColors.onPrimary),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: AlifSpacing.gutterXs),
                Text(
                  'Solve this quick math question to unlock the Parent Dashboard.',
                  style: AlifText.bodyMd(color: AlifColors.onPrimary),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AlifSpacing.gutterMd),
                // Card
                Expanded(
                  child: Center(
                    child: ToyBlockCard(
                      color: AlifColors.sunnyYellow,
                      radius: AlifRadius.xl,
                      padding: const EdgeInsets.all(AlifSpacing.gutterLg),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Text(
                                  'Solve to continue',
                                  style: AlifText.labelMd(),
                                ),
                              ),
                              const SizedBox(width: AlifSpacing.gutterSm),
                              _NewChip(onPressed: _newQuestion),
                            ],
                          ),
                          const SizedBox(height: AlifSpacing.gutterMd),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              vertical: AlifSpacing.gutterLg,
                              horizontal: AlifSpacing.gutterMd,
                            ),
                            decoration: BoxDecoration(
                              color: AlifColors.surfaceContainerLowest,
                              borderRadius: BorderRadius.circular(AlifRadius.lg),
                              border: Border.all(
                                color: AlifColors.amberOrange,
                                width: 2,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              _question.text,
                              key: const ValueKey('gate-question'),
                              style: AlifText.displayLgMobile(
                                color: AlifColors.primary,
                              ).copyWith(
                                fontFeatures: const [
                                  ui.FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: AlifSpacing.gutterMd),
                          FieldLabel('Your Answer', color: AlifColors.onSurface),
                          _AnswerField(
                            controller: _answer,
                            focusNode: _focus,
                            onSubmitted: _check,
                          ),
                          if (_error != null) ...[
                            const SizedBox(height: AlifSpacing.gutterMd),
                            Semantics(
                              liveRegion: true,
                              child: Text(
                                _error!,
                                textAlign: TextAlign.center,
                                style: AlifText.labelMd(color: AlifColors.error),
                              ),
                            ),
                          ],
                          const SizedBox(height: AlifSpacing.gutterMd),
                          ToyBlockButton(
                            label: 'Unlock Dashboard',
                            icon: Symbols.lock_open,
                            iconFilled: false,
                            onPressed: _check,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AlifSpacing.gutterMd),
                Padding(
                  padding: const EdgeInsets.only(bottom: AlifSpacing.gutterXs),
                  child: Text(
                    'Keeps kids safely inside their learning space.',
                    style: AlifText.labelSm(color: AlifColors.onPrimary),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NewChip extends StatelessWidget {
  const _NewChip({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'New question',
      excludeSemantics: true,
      child: Material(
        color: AlifColors.surfaceContainerLowest,
        shape: const StadiumBorder(
          side: BorderSide(color: AlifColors.amberOrange, width: 2),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AlifSpacing.gutterSm,
              vertical: AlifSpacing.gutterXs,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Symbols.refresh, size: 20, color: AlifColors.onSurface),
                const SizedBox(width: AlifSpacing.gutterXs),
                Text('New', style: AlifText.labelSm()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AnswerField extends StatelessWidget {
  const _AnswerField({
    required this.controller,
    required this.focusNode,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final VoidCallback onSubmitted;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color c) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(AlifRadius.md),
          borderSide: BorderSide(color: c, width: 2),
        );
    return TextField(
      controller: controller,
      focusNode: focusNode,
      keyboardType: TextInputType.number,
      textInputAction: TextInputAction.done,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(4),
      ],
      onSubmitted: (_) => onSubmitted(),
      textAlign: TextAlign.center,
      style: AlifText.bodyLg().copyWith(
        fontFeatures: const [ui.FontFeature.tabularFigures()],
      ),
      decoration: InputDecoration(
        hintText: 'Type the answer',
        hintStyle: AlifText.bodyLg(color: AlifColors.outline),
        filled: true,
        fillColor: AlifColors.surfaceContainerLowest,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AlifSpacing.gutterMd,
          vertical: AlifSpacing.gutterSm + 4,
        ),
        enabledBorder: border(AlifColors.amberOrange),
        focusedBorder: border(AlifColors.primary),
      ),
    );
  }
}
