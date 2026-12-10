import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/theme/alif_colors.dart';
import '../../../core/theme/alif_spacing.dart';
import '../../../core/theme/alif_typography.dart';
import '../../../widgets/poppy_eyes.dart';
import '../../../widgets/screen_parts.dart';
import '../../../widgets/toy_block.dart';

/// Green header of Login / Sign up: back button, big tappable poppy eyes
/// and a one-line greeting.
class AuthHeader extends StatelessWidget {
  const AuthHeader({super.key, required this.caption, this.signUp = false});

  final String caption;

  /// Sign up uses slightly different top spacing in the design.
  final bool signUp;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AlifSpacing.pageMargin,
        signUp ? AlifSpacing.gutterLg : AlifSpacing.gutterMd,
        AlifSpacing.pageMargin,
        AlifSpacing.gutterLg,
      ),
      child: Column(
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              MaybeBackButton(
                borderColor: AlifColors.sunnyYellow,
                semanticLabel: 'Back to parrot welcome',
              ),
              SizedBox(width: 40),
            ],
          ),
          const SizedBox(height: AlifSpacing.gutterSm),
          PoppyEyes.login(onTap: () {}),
          const SizedBox(height: AlifSpacing.gutterSm),
          Text(
            caption,
            style: AlifText.labelMd(color: AlifColors.onPrimary),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

/// The yellow card holding the auth form: `mx-gutter-md rounded-xl
/// bg-sunny-yellow border-2 border-amber-orange border-b-4`.
class AuthCard extends StatelessWidget {
  const AuthCard({super.key, required this.child, required this.padding});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AlifSpacing.gutterMd),
      child: ToyBlockCard(
        color: AlifColors.sunnyYellow,
        radius: AlifRadius.xl,
        padding: padding,
        child: child,
      ),
    );
  }
}

/// Segmented "Login | Sign up" pill on an amber track. The active side is
/// a white pill; tapping the other side switches screens.
class AuthModeToggle extends StatelessWidget {
  const AuthModeToggle({
    super.key,
    required this.loginActive,
    required this.onSwitch,
  });

  final bool loginActive;
  final VoidCallback onSwitch;

  @override
  Widget build(BuildContext context) {
    Widget side(String label, bool active) {
      final pill = AnimatedContainer(
        duration: AlifMotion.stateChange,
        padding: const EdgeInsets.symmetric(vertical: AlifSpacing.gutterSm),
        decoration: BoxDecoration(
          color: active
              ? AlifColors.surfaceContainerLowest
              : Colors.transparent,
          borderRadius: BorderRadius.circular(AlifRadius.full),
        ),
        alignment: Alignment.center,
        child: Text(label, style: AlifText.labelLg()),
      );
      return Expanded(
        child: Semantics(
          button: !active,
          selected: active,
          label: label,
          excludeSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: active ? null : onSwitch,
            child: pill,
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(AlifSpacing.gutterXs),
      decoration: BoxDecoration(
        color: AlifColors.amberOrange,
        borderRadius: BorderRadius.circular(AlifRadius.full),
      ),
      child: Row(
        children: [side('Login', loginActive), side('Sign up', !loginActive)],
      ),
    );
  }
}

/// Underline text field on the yellow card: label above, 2px dark
/// underline that turns green when focused.
class UnderlineField extends StatefulWidget {
  const UnderlineField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.obscure = false,
    this.showVisibilityToggle = false,
    this.keyboardType,
    this.textInputAction = TextInputAction.next,
    this.autofillHints,
    this.onSubmitted,
    this.dense = false,
    this.textCapitalization = TextCapitalization.none,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final bool obscure;

  /// Adds the eye button that shows / hides the password (Login).
  final bool showVisibilityToggle;
  final TextInputType? keyboardType;
  final TextInputAction textInputAction;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onSubmitted;

  /// Sign up uses `py-gutter-xs` instead of `py-gutter-sm`.
  final bool dense;
  final TextCapitalization textCapitalization;

  @override
  State<UnderlineField> createState() => _UnderlineFieldState();
}

class _UnderlineFieldState extends State<UnderlineField> {
  late bool _hidden = widget.obscure;

  @override
  Widget build(BuildContext context) {
    UnderlineInputBorder line(Color c) =>
        UnderlineInputBorder(borderSide: BorderSide(color: c, width: 2));
    final vPad = widget.dense ? AlifSpacing.gutterXs : AlifSpacing.gutterSm;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.label, style: AlifText.labelMd()),
        const SizedBox(height: AlifSpacing.gutterXs),
        TextField(
          controller: widget.controller,
          obscureText: _hidden,
          keyboardType: widget.keyboardType,
          textInputAction: widget.textInputAction,
          autofillHints: widget.autofillHints,
          onSubmitted: widget.onSubmitted,
          textCapitalization: widget.textCapitalization,
          autocorrect: false,
          enableSuggestions: !widget.obscure,
          style: AlifText.bodyMd(),
          decoration: InputDecoration(
            isDense: true,
            hintText: widget.hint,
            hintStyle: AlifText.bodyMd(color: AlifColors.onSurfaceVariant),
            contentPadding: EdgeInsets.symmetric(vertical: vPad),
            enabledBorder: line(AlifColors.onSurface),
            focusedBorder: line(AlifColors.primary),
            border: line(AlifColors.onSurface),
            suffixIconConstraints: const BoxConstraints(
              minWidth: 40,
              minHeight: 32,
            ),
            suffixIcon: widget.showVisibilityToggle
                ? IconButton(
                    tooltip: _hidden ? 'Show password' : 'Hide password',
                    padding: EdgeInsets.zero,
                    icon: Icon(
                      _hidden ? Symbols.visibility : Symbols.visibility_off,
                      color: AlifColors.onSurface,
                    ),
                    onPressed: () => setState(() => _hidden = !_hidden),
                  )
                : null,
          ),
        ),
      ],
    );
  }
}

/// The "Remember me" switch: yellow track with the white knob on the right
/// when on; grey track, knob left when off. 48×28.
class RememberMeSwitch extends StatelessWidget {
  const RememberMeSwitch({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      toggled: value,
      label: 'Remember me',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: () => onChanged(!value),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Remember me',
              style: AlifText.labelMd(color: AlifColors.onPrimary),
            ),
            const SizedBox(width: AlifSpacing.gutterSm),
            AnimatedContainer(
              duration: AlifMotion.stateChange,
              width: 48,
              height: 28,
              padding: const EdgeInsets.all(AlifSpacing.gutterXs),
              decoration: BoxDecoration(
                color: value
                    ? AlifColors.sunnyYellow
                    : AlifColors.outlineVariant,
                borderRadius: BorderRadius.circular(AlifRadius.full),
              ),
              child: AnimatedAlign(
                duration: AlifMotion.stateChange,
                alignment: value ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  width: 20,
                  height: 20,
                  decoration: const BoxDecoration(
                    color: AlifColors.surfaceContainerLowest,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Feedback line under the auth buttons: dark text for information, red
/// for errors.
class AuthMessage extends StatelessWidget {
  const AuthMessage({super.key, this.message, this.isError = false});

  final String? message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    if (message == null || message!.isEmpty) return const SizedBox.shrink();
    return Semantics(
      liveRegion: true,
      child: Text(
        message!,
        textAlign: TextAlign.center,
        style: AlifText.labelMd(
          color: isError ? AlifColors.error : AlifColors.onSurface,
        ),
      ),
    );
  }
}

final emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
