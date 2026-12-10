import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/alif_colors.dart';
import '../../core/theme/alif_spacing.dart';
import '../../state/session_scope.dart';
import '../../widgets/parrot_mascot.dart';
import '../../widgets/screen_parts.dart';
import '../../widgets/screen_shake.dart';
import '../../widgets/toy_block.dart';

/// Screen 2 — Parrot Welcome (first launch only).
///
/// The roaming parrot (tap for a kiss) and a "Start Learning" button that
/// opens Login (4). Pressing it records that the intro has been seen, so
/// later launches show Welcome back (3) instead.
class IntroScreen extends StatelessWidget {
  const IntroScreen({super.key});

  Future<void> _start(BuildContext context) async {
    final navigator = Navigator.of(context);
    await SessionScope.read(context).completeOnboarding();
    navigator.pushNamed(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    return AlifScaffold(
      background: AlifColors.sunnyYellow,
      safeTop: true,
      body: ScreenShake(
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AlifSpacing.pageMargin,
              vertical: AlifSpacing.gutterXl,
            ),
            child: Column(
              children: [
                const SizedBox(height: AlifSpacing.gutterMd),
                const Expanded(child: Center(child: ParrotMascot())),
                Padding(
                  padding: const EdgeInsets.only(bottom: AlifSpacing.gutterMd),
                  child: ToyBlockButton(
                    label: 'Start Learning',
                    icon: Symbols.play_circle,
                    onPressed: () => _start(context),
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
