import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../core/theme/alif_colors.dart';
import '../core/theme/alif_spacing.dart';
import '../core/theme/alif_typography.dart';

enum KidsTab {
  home('Home', Symbols.home),
  progress('Progress', Symbols.bar_chart),
  challenges('Challenges', Symbols.emoji_events),
  profile('Profile', Symbols.face);

  const KidsTab(this.label, this.icon);
  final String label;
  final IconData icon;
}

/// The child's bottom tab bar (Kids Home, Child Profile):
/// deep green `#00392B`, 4px sunny-yellow top border, four equal tabs.
/// The active tab is a yellow rounded block with a filled icon.
class KidsBottomNav extends StatelessWidget {
  const KidsBottomNav({
    super.key,
    required this.current,
    required this.onSelected,
  });

  final KidsTab current;
  final ValueChanged<KidsTab> onSelected;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return Container(
      decoration: const BoxDecoration(
        color: AlifColors.onPrimaryContainer,
        border: Border(
          top: BorderSide(color: AlifColors.sunnyYellow, width: 4),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        AlifSpacing.gutterMd,
        AlifSpacing.gutterSm,
        AlifSpacing.gutterMd,
        AlifSpacing.gutterSm + bottomInset,
      ),
      child: Row(
        children: [
          for (final (i, tab) in KidsTab.values.indexed) ...[
            if (i > 0) const SizedBox(width: AlifSpacing.gutterXs),
            Expanded(child: _tab(tab)),
          ],
        ],
      ),
    );
  }

  Widget _tab(KidsTab tab) {
    final active = tab == current;
    final color = active ? AlifColors.onSurface : AlifColors.onPrimary;
    return Semantics(
      button: true,
      selected: active,
      label: tab.label,
      excludeSemantics: true,
      child: Material(
        color: active ? AlifColors.sunnyYellow : Colors.transparent,
        borderRadius: BorderRadius.circular(AlifRadius.md),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => onSelected(tab),
          hoverColor: AlifColors.primary,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AlifSpacing.gutterXs),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(tab.icon, color: color, size: 24, fill: active ? 1 : 0),
                const SizedBox(height: AlifSpacing.gutterXs),
                Text(tab.label, style: AlifText.labelSm(color: color)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
