import 'package:flutter/material.dart';

import '../../core/theme/alif_colors.dart';
import '../../core/theme/alif_spacing.dart';
import '../../core/theme/alif_typography.dart';
import '../../state/session_scope.dart';
import '../../widgets/alif_avatar.dart';
import '../../widgets/child_header.dart';
import '../../widgets/feedback_text.dart';
import '../../widgets/kids_bottom_nav.dart';
import '../../widgets/poppy_eyes.dart';
import '../../widgets/screen_parts.dart';
import '../../widgets/yellow_header.dart';

/// Screen 8 — the selected child's own profile (Profile tab of Kids Home).
///
/// Read-only for the child: avatar, name, age and grade. Changes are made
/// by a grown-up in Manage Children (14 → 15 → 16).
class ChildProfileScreen extends StatelessWidget {
  const ChildProfileScreen({super.key});

  void _onTab(BuildContext context, KidsTab tab) {
    switch (tab) {
      case KidsTab.profile:
        break;
      case KidsTab.home:
        Navigator.of(context).maybePop();
      case KidsTab.progress:
      case KidsTab.challenges:
        showAlifToast(context, '${tab.label} is coming soon!');
    }
  }

  @override
  Widget build(BuildContext context) {
    final child = SessionScope.of(context).selectedChild;
    if (child == null) {
      // The child was removed meanwhile; Kids Home will redirect.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) Navigator.of(context).maybePop();
      });
      return const AlifScaffold(body: SizedBox.expand());
    }

    return AlifScaffold(
      backdrop: true,
      bottomBar: KidsBottomNav(
        current: KidsTab.profile,
        onSelected: (tab) => _onTab(context, tab),
      ),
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
                const Center(child: PoppyEyes.mini()),
                const SizedBox(height: AlifSpacing.gutterSm),
                ChildSummaryRow(child: child),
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
                  Text(
                    'My Avatar',
                    textAlign: TextAlign.center,
                    style: AlifText.labelMd(color: AlifColors.onPrimary),
                  ),
                  const SizedBox(height: AlifSpacing.gutterXs),
                  Center(
                    child: ChildAvatarCircle(
                      avatar: child.avatar,
                      size: 96,
                      semanticLabel: '${child.avatar.label} avatar',
                    ),
                  ),
                  const SizedBox(height: AlifSpacing.gutterMd),
                  _ReadOnlyField(label: "Child's Name", value: child.name),
                  const SizedBox(height: AlifSpacing.gutterSm),
                  _ReadOnlyField(label: 'Age', value: '${child.age} Years'),
                  const SizedBox(height: AlifSpacing.gutterSm),
                  _ReadOnlyField(label: 'Grade / Class', value: child.grade.label),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReadOnlyField extends StatelessWidget {
  const _ReadOnlyField({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      value: value,
      readOnly: true,
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FieldLabel(label),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: AlifSpacing.gutterMd,
              vertical: AlifSpacing.gutterSm,
            ),
            decoration: BoxDecoration(
              color: AlifColors.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(AlifRadius.md),
              border: Border.all(color: AlifColors.sunnyYellow, width: 2),
            ),
            child: Text(value, style: AlifText.bodyMd()),
          ),
        ],
      ),
    );
  }
}
