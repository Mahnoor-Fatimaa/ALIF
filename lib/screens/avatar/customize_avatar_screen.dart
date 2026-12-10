import 'dart:async';

import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../core/theme/alif_colors.dart';
import '../../core/theme/alif_spacing.dart';
import '../../core/theme/alif_typography.dart';
import '../../models/child_avatar.dart';
import '../../models/custom_avatar.dart';
import '../../services/child_repository.dart';
import '../../state/session_scope.dart';
import '../../widgets/bobbing.dart';
import '../../widgets/custom_avatar_painter.dart';
import '../../widgets/feedback_text.dart';
import '../../widgets/poppy_eyes.dart';
import '../../widgets/screen_parts.dart';
import '../../widgets/toy_block.dart';
import '../../widgets/yellow_header.dart';

/// Screen 16 — Avatar Builder (parent-only, from Edit Child's "Custom").
///
/// Pick gender, hair, expression and clothes; the drawing updates live.
/// "Save Avatar" stores the custom avatar on the child, shows a short
/// confirmation and returns the avatar to screen 15.
class CustomizeAvatarScreen extends StatefulWidget {
  const CustomizeAvatarScreen({super.key, required this.childId});

  final String childId;

  @override
  State<CustomizeAvatarScreen> createState() => _CustomizeAvatarScreenState();
}

class _CustomizeAvatarScreenState extends State<CustomizeAvatarScreen> {
  CustomAvatar? _avatar;
  bool _saving = false;
  String? _feedback;
  Timer? _closeTimer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_avatar != null) return;
    final child = SessionScope.read(context).childById(widget.childId);
    // Start from the child's current custom avatar, if they have one.
    _avatar = switch (child?.avatar) {
      CustomAvatarChoice(:final avatar) => avatar,
      _ => const CustomAvatar(),
    };
  }

  @override
  void dispose() {
    _closeTimer?.cancel();
    super.dispose();
  }

  void _set(CustomAvatar a) => setState(() {
        _avatar = a;
        _feedback = null;
      });

  Future<void> _save() async {
    final avatar = _avatar!;
    setState(() => _saving = true);
    try {
      await SessionScope.read(context)
          .updateAvatar(widget.childId, CustomAvatarChoice(avatar));
      if (!mounted) return;
      setState(() => _feedback = 'Avatar saved! (${avatar.gender.label}, '
          '${avatar.hair.label}, ${avatar.expression.label})');
      _closeTimer = Timer(const Duration(milliseconds: 900), () {
        if (mounted) Navigator.of(context).pop(avatar);
      });
    } on ChildRepositoryFailure catch (e) {
      if (mounted) setState(() => _feedback = e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final avatar = _avatar!;
    return AlifScaffold(
      backdrop: true,
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          YellowHeader(
            padding: const EdgeInsets.symmetric(
              horizontal: AlifSpacing.pageMargin,
              vertical: AlifSpacing.gutterMd,
            ),
            child: Column(
              children: [
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    MaybeBackButton(semanticLabel: 'Back to child profile'),
                    PoppyEyes.mini(width: 64),
                    SizedBox(width: 40),
                  ],
                ),
                const SizedBox(height: AlifSpacing.gutterSm),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Bobbing(
                      distance: 4,
                      child: Container(
                        width: 128,
                        height: 128,
                        alignment: Alignment.center,
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          color: AlifColors.surfaceContainerLowest,
                          shape: BoxShape.circle,
                          border: Border.all(color: AlifColors.primary, width: 4),
                        ),
                        child: CustomAvatarView(avatar: avatar, size: 120),
                      ),
                    ),
                    const SizedBox(width: AlifSpacing.gutterMd),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(
                              'Customize Avatar',
                              style: AlifText.headlineMd(),
                            ),
                          ),
                          const SizedBox(height: AlifSpacing.gutterXs),
                          Text(
                            avatar.summary,
                            style: AlifText.bodyMd(
                              color: AlifColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AlifSpacing.pageMargin,
              vertical: AlifSpacing.gutterMd,
            ),
            child: DeepGreenCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const FieldLabel('Boy or Girl'),
                  _OptionGrid<AvatarGender>(
                    values: AvatarGender.values,
                    selected: avatar.gender,
                    label: (g) => g.label,
                    icon: (g) =>
                        g == AvatarGender.girl ? Symbols.face_3 : Symbols.face_6,
                    columns: 2,
                    large: true,
                    onChanged: (g) => _set(avatar.copyWith(gender: g)),
                  ),
                  const SizedBox(height: AlifSpacing.gutterMd),
                  const FieldLabel('Hair Texture'),
                  _OptionGrid<AvatarHair>(
                    values: AvatarHair.values,
                    selected: avatar.hair,
                    label: (h) => h.label,
                    onChanged: (h) => _set(avatar.copyWith(hair: h)),
                  ),
                  const SizedBox(height: AlifSpacing.gutterMd),
                  const FieldLabel('Expression'),
                  _OptionGrid<AvatarExpression>(
                    values: AvatarExpression.values,
                    selected: avatar.expression,
                    label: (e) => e.label,
                    onChanged: (e) => _set(avatar.copyWith(expression: e)),
                  ),
                  const SizedBox(height: AlifSpacing.gutterMd),
                  const FieldLabel('Clothes'),
                  _OptionGrid<AvatarClothes>(
                    values: AvatarClothes.values,
                    selected: avatar.clothes,
                    label: (c) => c.label,
                    onChanged: (c) => _set(avatar.copyWith(clothes: c)),
                  ),
                  const SizedBox(height: AlifSpacing.gutterMd + AlifSpacing.gutterXs),
                  ToyBlockButton(
                    label: 'Save Avatar',
                    style: ToyBlockStyle.yellow,
                    icon: Symbols.check_circle,
                    busy: _saving,
                    onPressed: _closeTimer == null ? _save : null,
                  ),
                  if (_feedback != null) ...[
                    const SizedBox(height: AlifSpacing.gutterMd),
                    FeedbackText(_feedback),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A row of option buttons; the selected one is yellow with an amber
/// border, the others white with a jungle-teal border.
class _OptionGrid<T> extends StatelessWidget {
  const _OptionGrid({
    required this.values,
    required this.selected,
    required this.label,
    required this.onChanged,
    this.icon,
    this.columns = 4,
    this.large = false,
  });

  final List<T> values;
  final T selected;
  final String Function(T) label;
  final IconData Function(T)? icon;
  final ValueChanged<T> onChanged;
  final int columns;

  /// Gender buttons: `rounded-md px-gutter-md text-label-md` with an icon.
  final bool large;

  @override
  Widget build(BuildContext context) {
    final gap = large ? AlifSpacing.gutterSm : AlifSpacing.gutterXs;
    return Row(
      children: [
        for (final (i, v) in values.indexed) ...[
          if (i > 0) SizedBox(width: gap),
          Expanded(child: _button(v)),
        ],
      ],
    );
  }

  Widget _button(T v) {
    final isSelected = v == selected;
    final text = label(v);
    return Semantics(
      button: true,
      selected: isSelected,
      label: text,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(v),
        child: AnimatedContainer(
          duration: AlifMotion.stateChange,
          curve: AlifMotion.stateChangeCurve,
          padding: EdgeInsets.symmetric(
            vertical: AlifSpacing.gutterSm,
            horizontal: large ? AlifSpacing.gutterMd : 0,
          ),
          decoration: BoxDecoration(
            color: isSelected
                ? AlifColors.sunnyYellow
                : AlifColors.surfaceContainerLowest,
            borderRadius:
                BorderRadius.circular(large ? AlifRadius.md : AlifRadius.sm),
            border: Border.all(
              color: isSelected ? AlifColors.amberOrange : AlifColors.jungleTeal,
              width: 2,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon!(v), color: AlifColors.onSurface),
                const SizedBox(width: AlifSpacing.gutterXs),
              ],
              Flexible(
                child: Text(
                  text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: large ? AlifText.labelMd() : AlifText.labelSm(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
