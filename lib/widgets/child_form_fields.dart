import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../core/theme/alif_colors.dart';
import '../core/theme/alif_spacing.dart';
import '../core/theme/alif_typography.dart';
import '../models/grade.dart';
import '../models/level_policy.dart';

/// Age chips 3–8 in a 6-column grid (Add Child, Child Profile).
///
/// Selected: sunny yellow with an amber border. Others: white with a
/// jungle-teal border. `rounded-sm border-2 py-gutter-sm text-label-md`.
class AgeChips extends StatelessWidget {
  const AgeChips({
    super.key,
    required this.selected,
    required this.onChanged,
    this.enabled = true,
  });

  final int selected;
  final ValueChanged<int> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final (i, age) in LevelPolicy.ages.indexed) ...[
          if (i > 0) const SizedBox(width: AlifSpacing.gutterXs),
          Expanded(child: _chip(age)),
        ],
      ],
    );
  }

  Widget _chip(int age) {
    final isSelected = age == selected;
    return Semantics(
      button: true,
      selected: isSelected,
      label: 'Age $age',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? () => onChanged(age) : null,
        child: AnimatedContainer(
          duration: AlifMotion.stateChange,
          curve: AlifMotion.stateChangeCurve,
          padding: const EdgeInsets.symmetric(vertical: AlifSpacing.gutterSm),
          decoration: BoxDecoration(
            color: isSelected
                ? AlifColors.sunnyYellow
                : AlifColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(AlifRadius.sm),
            border: Border.all(
              color: isSelected ? AlifColors.amberOrange : AlifColors.jungleTeal,
              width: 2,
            ),
          ),
          alignment: Alignment.center,
          child: Text('$age', style: AlifText.labelMd()),
        ),
      ),
    );
  }
}

/// The "Grade / Class" select: white, 2px sunny-yellow border that turns
/// amber when open, `rounded-md px-gutter-md py-gutter-sm text-body-md`.
class GradeDropdown extends StatelessWidget {
  const GradeDropdown({
    super.key,
    required this.value,
    required this.onChanged,
    this.enabled = true,
  });

  final Grade value;
  final ValueChanged<Grade> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color c) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(AlifRadius.md),
          borderSide: BorderSide(color: c, width: 2),
        );

    return DropdownButtonFormField<Grade>(
      initialValue: value,
      isExpanded: true,
      onChanged: enabled ? (g) => g == null ? null : onChanged(g) : null,
      icon: const Icon(Symbols.expand_more, color: AlifColors.onSurface),
      style: AlifText.bodyMd(),
      dropdownColor: AlifColors.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(AlifRadius.md),
      decoration: InputDecoration(
        filled: true,
        fillColor: AlifColors.surfaceContainerLowest,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AlifSpacing.gutterMd,
          vertical: AlifSpacing.gutterSm + 2,
        ),
        enabledBorder: border(AlifColors.sunnyYellow),
        focusedBorder: border(AlifColors.amberOrange),
        disabledBorder: border(AlifColors.sunnyYellow),
      ),
      items: [
        for (final g in Grade.values)
          DropdownMenuItem(value: g, child: Text(g.label)),
      ],
    );
  }
}

/// The child-name field on green form cards: white fill, 2px sunny-yellow
/// border (amber when focused), `rounded-md text-body-md`.
class AlifBoxField extends StatelessWidget {
  const AlifBoxField({
    super.key,
    required this.controller,
    this.hintText,
    this.focusNode,
    this.readOnly = false,
    this.textInputAction,
    this.onSubmitted,
    this.maxLength,
    this.suffix,
    this.keyboardType,
    this.textAlign = TextAlign.start,
    this.style,
  });

  final TextEditingController controller;
  final String? hintText;
  final FocusNode? focusNode;
  final bool readOnly;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final int? maxLength;
  final Widget? suffix;
  final TextInputType? keyboardType;
  final TextAlign textAlign;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color c) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(AlifRadius.md),
          borderSide: BorderSide(color: c, width: 2),
        );

    return TextField(
      controller: controller,
      focusNode: focusNode,
      readOnly: readOnly,
      textInputAction: textInputAction,
      onSubmitted: onSubmitted,
      keyboardType: keyboardType,
      textAlign: textAlign,
      textCapitalization: TextCapitalization.words,
      maxLength: maxLength,
      style: style ?? AlifText.bodyMd(),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: AlifText.bodyMd(color: AlifColors.onSurfaceVariant),
        counterText: '',
        filled: true,
        fillColor: AlifColors.surfaceContainerLowest,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AlifSpacing.gutterMd,
          vertical: AlifSpacing.gutterSm + 4,
        ),
        suffixIcon: suffix,
        enabledBorder: border(AlifColors.sunnyYellow),
        focusedBorder: border(AlifColors.amberOrange),
        border: border(AlifColors.sunnyYellow),
      ),
    );
  }
}
