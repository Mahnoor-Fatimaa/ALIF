import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../core/routes/app_router.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/alif_colors.dart';
import '../../core/theme/alif_spacing.dart';
import '../../core/theme/alif_typography.dart';
import '../../models/child_avatar.dart';
import '../../models/child_profile.dart';
import '../../models/custom_avatar.dart';
import '../../models/grade.dart';
import '../../services/child_repository.dart';
import '../../state/session_scope.dart';
import '../../widgets/alif_avatar.dart';
import '../../widgets/child_form_fields.dart';
import '../../widgets/child_header.dart';
import '../../widgets/custom_avatar_painter.dart';
import '../../widgets/feedback_text.dart';
import '../../widgets/poppy_eyes.dart';
import '../../widgets/screen_parts.dart';
import '../../widgets/toy_block.dart';
import '../../widgets/yellow_header.dart';
import '../profiles/add_child_screen.dart';

/// Screen 15 — Edit a child's profile (parent-only, from Manage Children).
///
/// Pick a preset avatar or "Custom" (opens the Avatar Builder, 16), change
/// the name, age and grade, then "Save Changes" returns to 14 with a
/// confirmation message.
class EditChildScreen extends StatefulWidget {
  const EditChildScreen({super.key, required this.childId});

  final String childId;

  @override
  State<EditChildScreen> createState() => _EditChildScreenState();
}

class _EditChildScreenState extends State<EditChildScreen> {
  final _name = TextEditingController();
  final _nameFocus = FocusNode();
  ChildProfile? _original;
  late ChildAvatar _avatar;
  late int _age;
  late Grade _grade;
  bool _saving = false;
  String? _feedback;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_original != null) return;
    final child = SessionScope.read(context).childById(widget.childId);
    if (child == null) return;
    _original = child;
    _name.text = child.name;
    _avatar = child.avatar;
    _age = child.age;
    _grade = child.grade;
  }

  @override
  void dispose() {
    _name.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  void _editName() {
    _nameFocus.requestFocus();
    _name.selection =
        TextSelection(baseOffset: 0, extentOffset: _name.text.length);
  }

  Future<void> _openBuilder() async {
    final result = await AppNav.openParentOnly<CustomAvatar>(
      context,
      AppRoutes.customizeAvatar,
      arguments: widget.childId,
    );
    if (result != null && mounted) {
      setState(() => _avatar = CustomAvatarChoice(result));
    }
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _feedback = "Please enter your child's name.");
      return;
    }
    final session = SessionScope.read(context);
    final current = session.childById(widget.childId) ?? _original!;
    setState(() => _saving = true);
    try {
      await session.updateChild(
        current.copyWith(name: name, age: _age, grade: _grade, avatar: _avatar),
      );
      if (!mounted) return;
      Navigator.of(context).pop('Saved! $name (${_avatar.label} avatar) updated.');
    } on ChildRepositoryFailure catch (e) {
      if (mounted) setState(() => _feedback = e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final live = SessionScope.of(context).childById(widget.childId);
    if (live == null || _original == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).maybePop();
      });
      return const AlifScaffold(body: SizedBox.expand());
    }

    return AlifScaffold(
      backdrop: true,
      body: ListView(
        padding: EdgeInsets.zero,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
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
                    MaybeBackButton(),
                    PoppyEyes.mini(),
                    SizedBox(width: 40),
                  ],
                ),
                const SizedBox(height: AlifSpacing.gutterSm),
                ChildSummaryRow(child: live),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AlifSpacing.pageMargin,
              AlifSpacing.gutterSm,
              AlifSpacing.pageMargin,
              AlifSpacing.gutterLg,
            ),
            child: DeepGreenCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const FieldLabel('Choose Avatar'),
                  _AvatarPicker(
                    selected: _avatar,
                    onPreset: (p) => setState(() => _avatar = PresetAvatar(p)),
                    onCustom: _openBuilder,
                  ),
                  const SizedBox(height: AlifSpacing.gutterMd),
                  const FieldLabel("Child's Name"),
                  AlifBoxField(
                    controller: _name,
                    focusNode: _nameFocus,
                    hintText: "Enter child's name",
                    maxLength: AddChildScreen.nameMaxLength,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _save(),
                    suffix: IconButton(
                      tooltip: "Edit child's name",
                      onPressed: _editName,
                      icon: const Icon(
                        Symbols.edit,
                        size: 18,
                        color: AlifColors.primary,
                      ),
                      constraints:
                          const BoxConstraints.tightFor(width: 32, height: 32),
                      padding: EdgeInsets.zero,
                    ),
                  ),
                  const SizedBox(height: AlifSpacing.gutterSm),
                  const FieldLabel('Age (Years)'),
                  AgeChips(
                    selected: _age,
                    enabled: !_saving,
                    onChanged: (a) => setState(() => _age = a),
                  ),
                  const SizedBox(height: AlifSpacing.gutterSm),
                  const FieldLabel('Grade / Class'),
                  GradeDropdown(
                    value: _grade,
                    enabled: !_saving,
                    onChanged: (g) => setState(() => _grade = g),
                  ),
                  const SizedBox(height: AlifSpacing.gutterSm + AlifSpacing.gutterXs),
                  ToyBlockButton(
                    label: 'Save Changes',
                    style: ToyBlockStyle.yellow,
                    icon: Symbols.check_circle,
                    busy: _saving,
                    onPressed: _save,
                  ),
                  if (_feedback != null) ...[
                    const SizedBox(height: AlifSpacing.gutterSm),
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

/// Five round tiles: Parrot, Bunny, Fox, Panda and Custom.
class _AvatarPicker extends StatelessWidget {
  const _AvatarPicker({
    required this.selected,
    required this.onPreset,
    required this.onCustom,
  });

  final ChildAvatar selected;
  final ValueChanged<AvatarPreset> onPreset;
  final VoidCallback onCustom;

  @override
  Widget build(BuildContext context) {
    final customAvatar = switch (selected) {
      CustomAvatarChoice(:final avatar) => avatar,
      _ => null,
    };
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = AlifSpacing.gutterXs;
        final size = (constraints.maxWidth - gap * 4) / 5;
        return Row(
          children: [
            for (final preset in AvatarPreset.values) ...[
              _tile(
                size: size,
                label: 'Choose ${preset.label} avatar',
                isSelected: selected is PresetAvatar &&
                    (selected as PresetAvatar).preset == preset,
                onTap: () => onPreset(preset),
                child: (isSelected) => ChildAvatarCircle(
                  avatar: PresetAvatar(preset),
                  size: size,
                  borderColor: isSelected
                      ? AlifColors.sunnyYellow
                      : AlifColors.jungleTeal,
                  borderWidth: isSelected ? 4 : 2,
                ),
              ),
              const SizedBox(width: gap),
            ],
            _tile(
              size: size,
              label: customAvatar == null
                  ? 'Create custom avatar'
                  : 'Edit custom avatar',
              isSelected: customAvatar != null,
              onTap: onCustom,
              child: (isSelected) => isSelected
                  ? AlifAvatar(
                      size: size,
                      borderColor: AlifColors.sunnyYellow,
                      borderWidth: 4,
                      child: CustomAvatarView(avatar: customAvatar!),
                    )
                  : DashedBorder(
                      color: AlifColors.sunnyYellow,
                      circle: true,
                      child: Container(
                        width: size,
                        height: size,
                        decoration: const BoxDecoration(
                          color: AlifColors.surfaceContainerLowest,
                          shape: BoxShape.circle,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Symbols.palette, color: AlifColors.primary),
                            Text(
                              'Custom',
                              style: AlifText.labelSm().copyWith(
                                fontSize: 10,
                                height: 1,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _tile({
    required double size,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    required Widget Function(bool isSelected) child,
  }) {
    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox.square(dimension: size, child: child(isSelected)),
      ),
    );
  }
}
