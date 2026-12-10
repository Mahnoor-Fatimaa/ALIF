import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../core/constants/alif_assets.dart';
import '../../core/routes/app_router.dart';
import '../../core/theme/alif_colors.dart';
import '../../core/theme/alif_spacing.dart';
import '../../core/theme/alif_typography.dart';
import '../../models/child_profile.dart';
import '../../models/grade.dart';
import '../../services/child_repository.dart';
import '../../state/session_scope.dart';
import '../../widgets/alif_dialog.dart';
import '../../widgets/child_form_fields.dart';
import '../../widgets/feedback_text.dart';
import '../../widgets/screen_parts.dart';
import '../../widgets/toy_block.dart';
import '../../widgets/yellow_header.dart';

/// Screen 11 — Add a Child Profile (parent-only), with the confirmation
/// dialog (12) and the success dialog (13).
///
/// "Done" on 13 opens the parent area (10) so the parent sees the new
/// child in the family list.
class AddChildScreen extends StatefulWidget {
  const AddChildScreen({super.key});

  static const nameMaxLength = 20;

  @override
  State<AddChildScreen> createState() => _AddChildScreenState();
}

class _AddChildScreenState extends State<AddChildScreen> {
  final _name = TextEditingController();
  int _age = 5;
  Grade _grade = Grade.defaultForNewChild;
  bool _saving = false;
  String? _feedback;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _feedback = "Please enter your child's name.");
      return;
    }
    final session = SessionScope.read(context);
    if (!session.canAddChild) {
      setState(() => _feedback = ChildRepositoryFailure.limitReached.message);
      return;
    }
    setState(() => _feedback = null);

    // 12 — Save as New Child Profile?
    final confirmed = await showAlifDialog<bool>(
      context: context,
      builder: (context) => AlifMessageDialog(
        badge: const DialogBadge.save(icon: Symbols.person_add),
        title: 'Save as New Child Profile',
        message: 'Add this new child profile under your parent account?',
        actions: [
          ToyBlockButton(
            label: 'Cancel',
            style: ToyBlockStyle.neutral,
            size: ToyBlockSize.compact,
            onPressed: () => Navigator.pop(context, false),
          ),
          ToyBlockButton(
            label: 'Save Profile',
            style: ToyBlockStyle.yellow,
            size: ToyBlockSize.compact,
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _saving = true);
    try {
      await session.addChild(NewChild(name: name, age: _age, grade: _grade));
    } on ChildRepositoryFailure catch (e) {
      if (mounted) setState(() => _feedback = e.message);
      return;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
    if (!mounted) return;

    // 13 — Child Profile Added Successfully!
    await showAlifDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlifMessageDialog(
        badge: const DialogBadge.success(icon: Symbols.check_circle),
        title: 'Child Profile Added Successfully!',
        message:
            "Your child's profile has been saved and is ready to start learning.",
        actions: [
          ToyBlockButton(
            label: 'Done',
            style: ToyBlockStyle.yellow,
            size: ToyBlockSize.compact,
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
    if (mounted) AppNav.toParentAreaAfterAdd(context);
  }

  @override
  Widget build(BuildContext context) {
    final existing = SessionScope.of(context).childList;
    return AlifScaffold(
      backdrop: true,
      body: ListView(
        padding: EdgeInsets.zero,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          YellowHeader(
            padding: const EdgeInsets.fromLTRB(
              AlifSpacing.pageMargin,
              AlifSpacing.gutterLg,
              AlifSpacing.pageMargin,
              AlifSpacing.gutterXl,
            ),
            child: Column(
              children: [
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    MaybeBackButton(),
                    HeaderPill(
                      icon: Symbols.person_add,
                      label: 'New Learner',
                      background: AlifColors.primary,
                      foreground: AlifColors.onPrimary,
                    ),
                    SizedBox(width: 40),
                  ],
                ),
                const SizedBox(height: AlifSpacing.gutterMd),
                Container(
                  width: 96,
                  height: 96,
                  padding: const EdgeInsets.all(AlifSpacing.gutterXs),
                  decoration: BoxDecoration(
                    color: AlifColors.primary,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AlifColors.surfaceContainerLowest,
                      width: 4,
                    ),
                  ),
                  child: ClipOval(
                    child: Image.asset(
                      AlifAssets.mascotWelcoming,
                      fit: BoxFit.contain,
                      semanticLabel: 'Alif parrot welcoming a new child',
                    ),
                  ),
                ),
                const SizedBox(height: AlifSpacing.gutterSm),
                Semantics(
                  header: true,
                  child: Text(
                    'Add a Child Profile',
                    style: AlifText.headlineLgMobile(),
                    textAlign: TextAlign.center,
                  ),
                ),
                if (existing.isNotEmpty) ...[
                  const SizedBox(height: AlifSpacing.gutterMd),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: AlifSpacing.gutterSm,
                    runSpacing: AlifSpacing.gutterSm,
                    children: [
                      for (final c in existing) _ProfileChip(child: c),
                    ],
                  ),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AlifSpacing.pageMargin,
              vertical: AlifSpacing.gutterLg,
            ),
            child: ToyBlockCard(
              color: AlifColors.primary,
              borderColor: AlifColors.jungleTeal,
              radius: AlifRadius.xl,
              padding: const EdgeInsets.all(AlifSpacing.gutterLg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const FieldLabel("Child's Name"),
                  AlifBoxField(
                    controller: _name,
                    hintText: 'e.g. Hamza',
                    maxLength: AddChildScreen.nameMaxLength,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _submit(),
                  ),
                  const SizedBox(height: AlifSpacing.gutterMd),
                  const FieldLabel('Age (Years)'),
                  AgeChips(
                    selected: _age,
                    enabled: !_saving,
                    onChanged: (a) => setState(() => _age = a),
                  ),
                  const SizedBox(height: AlifSpacing.gutterMd),
                  const FieldLabel('Grade / Class'),
                  GradeDropdown(
                    value: _grade,
                    enabled: !_saving,
                    onChanged: (g) => setState(() => _grade = g),
                  ),
                  const SizedBox(height: AlifSpacing.gutterMd + AlifSpacing.gutterXs),
                  ToyBlockButton(
                    label: 'Save Child Profile',
                    style: ToyBlockStyle.yellow,
                    icon: Symbols.check_circle,
                    iconFilled: false,
                    busy: _saving,
                    onPressed: _submit,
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

/// "Sarah · Age 6" chip for a child already in the family.
class _ProfileChip extends StatelessWidget {
  const _ProfileChip({required this.child});

  final ChildProfile child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AlifSpacing.gutterMd,
        vertical: AlifSpacing.gutterXs,
      ),
      decoration: BoxDecoration(
        color: AlifColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AlifRadius.full),
        border: Border.all(color: AlifColors.pistachioGreen, width: 2),
      ),
      child: Text('${child.name} · Age ${child.age}', style: AlifText.labelMd()),
    );
  }
}

