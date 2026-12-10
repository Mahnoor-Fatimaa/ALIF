import 'dart:async';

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

/// Screens 6 and 10 — Family Profiles (identical Stitch designs).
///
/// * **6, Choose a Child** (child-facing): tap a child to open Kids Home.
///   "Manage" and "Add Child" go through the Parental Gate unless a grown-up
///   has just logged in / signed up / passed the gate.
/// * **10, Parent area** ([ChooseChildScreen.parentArea], parent-only):
///   the same layout, plus "Log out"; Manage and Add Child open directly.
///
/// Both show an empty state when the family has no children yet.
class ChooseChildScreen extends StatefulWidget {
  const ChooseChildScreen({super.key}) : parentArea = false;
  const ChooseChildScreen.parentArea({super.key}) : parentArea = true;

  final bool parentArea;

  @override
  State<ChooseChildScreen> createState() => _ChooseChildScreenState();
}

class _ChooseChildScreenState extends State<ChooseChildScreen> {
  String? _tappedId;
  String? _feedback;
  Timer? _openTimer;

  @override
  void dispose() {
    _openTimer?.cancel();
    super.dispose();
  }

  void _openChild(ChildProfile child) {
    if (_openTimer != null) return;
    setState(() {
      _tappedId = child.id;
      _feedback = 'Yay! Opening Urdu alphabet adventure...';
    });
    // A short pause so the yellow ring and message are seen.
    _openTimer = Timer(const Duration(milliseconds: 450), () {
      _openTimer = null;
      if (mounted) AppNav.openKidsHome(context, child.id);
    });
  }

  Future<void> _logOut() async {
    final confirmed = await showAlifDialog<bool>(
      context: context,
      blur: false,
      barrierOpacity: 0.6,
      builder: (context) => AlifConfirmDialog(
        icon: Symbols.logout,
        iconBackground: AlifColors.errorContainer,
        iconColor: AlifColors.onErrorContainer,
        title: 'Log out?',
        message: 'You will need your parent email and password to come back.',
        actions: [
          ToyBlockButton(
            label: 'Cancel',
            style: ToyBlockStyle.neutral,
            size: ToyBlockSize.compact,
            onPressed: () => Navigator.pop(context, false),
          ),
          ToyBlockButton(
            label: 'Log out',
            style: ToyBlockStyle.danger,
            size: ToyBlockSize.compact,
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await SessionScope.read(context).signOut();
    if (mounted) AppNav.toLoginRoot(context);
  }

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    final children = session.childList;
    final parentName = session.parent?.name ?? 'Parent';

    return AlifScaffold(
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
                  title: 'Parent Account',
                  subtitle: '$parentName · Family Space',
                  actions: [
                    BannerChip(
                      icon: Symbols.tune,
                      label: 'Manage',
                      onPressed: () => AppNav.openParentOnly(
                        context,
                        AppRoutes.manageChildren,
                      ),
                    ),
                    if (widget.parentArea)
                      BannerChip(
                        icon: Symbols.logout,
                        label: 'Log out',
                        onPressed: _logOut,
                      ),
                  ],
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
                  title: 'Choose a Child',
                  trailing: CountPill(
                    count: children.length,
                    max: ChildRepository.maxChildren,
                  ),
                ),
                const SizedBox(height: AlifSpacing.gutterMd),
                if (!session.childrenLoaded)
                  const Padding(
                    padding: EdgeInsets.all(AlifSpacing.section),
                    child: Center(
                      child: CircularProgressIndicator(
                        color: AlifColors.sunnyYellow,
                      ),
                    ),
                  )
                else ...[
                  if (children.isEmpty) ...[
                    const NoChildrenState(),
                    const SizedBox(height: AlifSpacing.gutterMd),
                  ],
                  _ChildGrid(
                    children: children,
                    tappedId: _tappedId,
                    showAdd: session.canAddChild,
                    onChild: _openChild,
                    onAdd: () =>
                        AppNav.openParentOnly(context, AppRoutes.addChild),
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

/// Card colours cycle per child, as in the design (pistachio, cerulean,
/// coral), extended for children 4 and 5.
const _cardColors = [
  (AlifColors.pistachioGreen, AlifColors.pistachioGreen, AlifColors.onSurface),
  (AlifColors.ceruleanBlue, AlifColors.ceruleanBlue, AlifColors.onPrimary),
  (AlifColors.coralRed, AlifColors.sunnyYellow, AlifColors.onSurface),
  (AlifColors.amberOrange, AlifColors.amberOrange, AlifColors.onSurface),
  (AlifColors.jungleTeal, AlifColors.jungleTeal, AlifColors.onPrimary),
];

class _ChildGrid extends StatelessWidget {
  const _ChildGrid({
    required this.children,
    required this.tappedId,
    required this.showAdd,
    required this.onChild,
    required this.onAdd,
  });

  final List<ChildProfile> children;
  final String? tappedId;
  final bool showAdd;
  final ValueChanged<ChildProfile> onChild;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final tiles = <Widget>[
      for (final (i, child) in children.indexed)
        _ChildCard(
          child: child,
          colors: _cardColors[i % _cardColors.length],
          selected: child.id == tappedId,
          onTap: () => onChild(child),
        ),
      if (showAdd) _AddChildCard(onTap: onAdd),
    ];
    final rows = <Widget>[];
    for (var i = 0; i < tiles.length; i += 2) {
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: tiles[i]),
              const SizedBox(width: AlifSpacing.gutterMd),
              Expanded(
                child: i + 1 < tiles.length ? tiles[i + 1] : const SizedBox(),
              ),
            ],
          ),
        ),
      );
      if (i + 2 < tiles.length) {
        rows.add(const SizedBox(height: AlifSpacing.gutterMd));
      }
    }
    return Column(children: rows);
  }
}

class _ChildCard extends StatelessWidget {
  const _ChildCard({
    required this.child,
    required this.colors,
    required this.selected,
    required this.onTap,
  });

  final ChildProfile child;
  final (Color border, Color pill, Color pillText) colors;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (border, pill, pillText) = colors;
    return PressDown(
      onTap: onTap,
      semanticLabel: 'Play as ${child.name}',
      child: AnimatedContainer(
        duration: AlifMotion.stateChange,
        padding: const EdgeInsets.all(AlifSpacing.gutterMd),
        decoration: BoxDecoration(
          color: AlifColors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(AlifRadius.xl),
          border: Border.all(color: border, width: 4),
          // `ring-4 ring-sunny-yellow` on the selected child.
          boxShadow: [
            if (selected)
              const BoxShadow(color: AlifColors.sunnyYellow, spreadRadius: 4),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ChildAvatarCircle(
              avatar: child.avatar,
              size: 80,
              borderWidth: 0,
              borderColor: Colors.transparent,
              background: AlifColors.surfaceContainerLow,
              semanticLabel: "${child.name}'s avatar",
            ),
            const SizedBox(height: AlifSpacing.gutterSm),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AlifSpacing.gutterSm,
                vertical: AlifSpacing.gutterXs,
              ),
              decoration: BoxDecoration(
                color: pill,
                borderRadius: BorderRadius.circular(AlifRadius.full),
              ),
              child: Text('Tap to Play', style: AlifText.labelMd(color: pillText)),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddChildCard extends StatelessWidget {
  const _AddChildCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressDown(
      onTap: onTap,
      semanticLabel: 'Add Child',
      child: DashedBorder(
        color: AlifColors.amberOrange,
        child: Container(
          constraints: const BoxConstraints(minHeight: 160),
          padding: const EdgeInsets.all(AlifSpacing.gutterMd),
          decoration: BoxDecoration(
            color: AlifColors.sunnyYellow,
            borderRadius: BorderRadius.circular(AlifRadius.xl),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AlifColors.surfaceContainerLowest,
                  shape: BoxShape.circle,
                  border: Border.all(color: AlifColors.amberOrange, width: 2),
                ),
                child: const Icon(Symbols.person_add, color: AlifColors.primary),
              ),
              const SizedBox(height: AlifSpacing.gutterSm),
              Text('Add Child', style: AlifText.labelMd()),
            ],
          ),
        ),
      ),
    );
  }
}
