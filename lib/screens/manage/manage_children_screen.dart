import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../core/routes/app_router.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/alif_colors.dart';
import '../../core/theme/alif_spacing.dart';
import '../../core/theme/alif_typography.dart';
import '../../models/child_profile.dart';
import '../../services/child_repository.dart';
import '../../state/session_scope.dart';
import '../../widgets/alif_avatar.dart';
import '../../widgets/alif_dialog.dart';
import '../../widgets/feedback_text.dart';
import '../../widgets/poppy_eyes.dart';
import '../../widgets/screen_parts.dart';
import '../../widgets/toy_block.dart';
import '../../widgets/yellow_header.dart';

/// Screen 14 — Manage Children (parent-only).
///
/// Tap a child (or ✏️) to edit them (15); 🗑 asks before deleting.
class ManageChildrenScreen extends StatefulWidget {
  const ManageChildrenScreen({super.key});

  @override
  State<ManageChildrenScreen> createState() => _ManageChildrenScreenState();
}

/// Avatar ring colours per row, as in the design.
const _ringColors = [
  AlifColors.sunnyYellow,
  AlifColors.ceruleanBlue,
  AlifColors.pistachioGreen,
  AlifColors.coralRed,
  AlifColors.amberOrange,
];

class _ManageChildrenScreenState extends State<ManageChildrenScreen> {
  String? _feedback;

  Future<void> _edit(ChildProfile child) async {
    final message = await AppNav.openParentOnly<String>(
      context,
      AppRoutes.editChild,
      arguments: child.id,
    );
    if (message != null && mounted) setState(() => _feedback = message);
  }

  Future<void> _delete(ChildProfile child) async {
    final confirmed = await showAlifDialog<bool>(
      context: context,
      blur: false,
      barrierOpacity: 0.6,
      builder: (context) => AlifConfirmDialog(
        icon: Symbols.warning,
        iconBackground: AlifColors.errorContainer,
        iconColor: AlifColors.onErrorContainer,
        title: 'Delete ${child.name}?',
        message: "Remove ${child.name}'s profile from your parent account? "
            'This action cannot be undone.',
        actions: [
          ToyBlockButton(
            label: 'Cancel',
            style: ToyBlockStyle.neutral,
            size: ToyBlockSize.compact,
            onPressed: () => Navigator.pop(context, false),
          ),
          ToyBlockButton(
            label: 'Delete',
            style: ToyBlockStyle.danger,
            size: ToyBlockSize.compact,
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await SessionScope.read(context).deleteChild(child.id);
      if (mounted) setState(() => _feedback = "${child.name}'s profile was removed.");
    } on ChildRepositoryFailure catch (e) {
      if (mounted) setState(() => _feedback = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    final children = session.childList;
    final parentName = session.parent?.name ?? 'Parent';

    return AlifScaffold(
      backdrop: true,
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          YellowHeader(
            child: Column(
              children: [
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    MaybeBackButton(),
                    PoppyEyes.header(),
                    SizedBox(width: 40),
                  ],
                ),
                const SizedBox(height: AlifSpacing.gutterMd),
                ParentBanner(
                  title: parentName,
                  subtitle: 'Parent Account · Manage Children',
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AlifSpacing.pageMargin,
              vertical: AlifSpacing.gutterLg,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TitleRow(
                  title: 'Manage Children',
                  trailing: CountPill(
                    count: children.length,
                    max: ChildRepository.maxChildren,
                  ),
                ),
                const SizedBox(height: AlifSpacing.gutterMd),
                if (children.isEmpty)
                  const NoChildrenState()
                else
                  for (final (i, child) in children.indexed) ...[
                    if (i > 0) const SizedBox(height: AlifSpacing.gutterSm),
                    _ChildRow(
                      child: child,
                      ringColor: _ringColors[i % _ringColors.length],
                      onEdit: () => _edit(child),
                      onDelete: () => _delete(child),
                    ),
                  ],
                const SizedBox(height: AlifSpacing.gutterMd),
                FeedbackText(_feedback),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ChildRow extends StatelessWidget {
  const _ChildRow({
    required this.child,
    required this.ringColor,
    required this.onEdit,
    required this.onDelete,
  });

  final ChildProfile child;
  final Color ringColor;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return ToyBlockCard(
      radius: AlifRadius.xl,
      padding: const EdgeInsets.all(AlifSpacing.gutterSm),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              label: 'Open ${child.name}, ${child.ageAndGrade}',
              excludeSemantics: true,
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(AlifRadius.lg),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onEdit,
                  hoverColor: AlifColors.surfaceContainerLow,
                  child: Padding(
                    padding: const EdgeInsets.all(AlifSpacing.gutterXs),
                    child: Row(
                      children: [
                        ChildAvatarCircle(
                          avatar: child.avatar,
                          size: 56,
                          borderColor: ringColor,
                          borderWidth: 2,
                          background: AlifColors.surfaceContainerLow,
                        ),
                        const SizedBox(width: AlifSpacing.gutterSm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                child.name,
                                style: AlifText.titleMd(),
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                child.ageAndGrade,
                                style: AlifText.bodyMd(
                                  color: AlifColors.onSurfaceVariant,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: AlifSpacing.gutterSm),
          _SmallRoundButton(
            icon: Symbols.edit,
            background: AlifColors.sunnyYellow,
            border: AlifColors.amberOrange,
            iconColor: AlifColors.onSurface,
            semanticLabel: "Edit ${child.name}'s profile",
            onPressed: onEdit,
          ),
          const SizedBox(width: AlifSpacing.gutterXs),
          _SmallRoundButton(
            icon: Symbols.delete,
            background: AlifColors.errorContainer,
            border: AlifColors.coralRed,
            iconColor: AlifColors.onErrorContainer,
            semanticLabel: "Delete ${child.name}'s profile",
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}

/// 32px round icon button (edit / delete).
class _SmallRoundButton extends StatelessWidget {
  const _SmallRoundButton({
    required this.icon,
    required this.background,
    required this.border,
    required this.iconColor,
    required this.semanticLabel,
    required this.onPressed,
  });

  final IconData icon;
  final Color background;
  final Color border;
  final Color iconColor;
  final String semanticLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return PressDown(
      onTap: onPressed,
      semanticLabel: semanticLabel,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: background,
          shape: BoxShape.circle,
          border: Border.all(color: border),
        ),
        child: Icon(icon, size: 16, color: iconColor),
      ),
    );
  }
}
