import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../core/constants/alif_assets.dart';
import '../../core/routes/app_router.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/alif_colors.dart';
import '../../core/theme/alif_spacing.dart';
import '../../core/theme/alif_typography.dart';
import '../../models/child_profile.dart';
import '../../state/session_scope.dart';
import '../../widgets/feedback_text.dart';
import '../../widgets/kids_bottom_nav.dart';
import '../../widgets/poppy_eyes.dart';
import '../../widgets/screen_parts.dart';
import '../../widgets/sound_toggle_button.dart';
import '../../widgets/yellow_header.dart';
import 'widgets/home_widgets.dart';

/// Screen 7 — Kids Home, the selected child's learning dashboard.
///
/// * Header: mute button (left), mini eyes, 🔒 lock → Parental Gate (9) →
///   parent area (10). The jumping parrot greets the child by name; tap it
///   for a chirp and a spoken greeting.
/// * Streak card, the four learning modules and the camera card. Modules
///   are outside Module 1, so tapping one shows "Opening …" (as in Stitch).
/// * Bottom tabs: Profile → Child Profile (8); Progress and Challenges show
///   "coming soon".
class KidsHomeScreen extends StatefulWidget {
  const KidsHomeScreen({super.key});

  @override
  State<KidsHomeScreen> createState() => _KidsHomeScreenState();
}

class _KidsHomeScreenState extends State<KidsHomeScreen> {
  String? _feedback;
  bool _talked = false;
  bool _redirecting = false;

  void _openModule(String name) {
    // Module 6 (Stories & Poems) is built; the other modules still show
    // "Opening …" until they are.
    if (name == 'Stories') {
      Navigator.of(context).pushNamed(AppRoutes.stories);
      return;
    }
    setState(() => _feedback = 'Opening $name...');
  }

  void _onTab(KidsTab tab) {
    switch (tab) {
      case KidsTab.home:
        break;
      case KidsTab.profile:
        Navigator.of(context).pushNamed(AppRoutes.childProfile);
      case KidsTab.progress:
      case KidsTab.challenges:
        showAlifToast(context, '${tab.label} is coming soon!');
    }
  }

  /// No child selected (e.g. it was deleted): go back to Choose a Child.
  void _redirect() {
    if (_redirecting) return;
    _redirecting = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) AppNav.toChooseChildRoot(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    final child = session.selectedChild;
    if (child == null) {
      if (session.childrenLoaded) _redirect();
      return const AlifScaffold(
        body: Center(
          child: CircularProgressIndicator(color: AlifColors.sunnyYellow),
        ),
      );
    }

    return AlifScaffold(
      backdrop: true,
      bottomBar: KidsBottomNav(current: KidsTab.home, onSelected: _onTab),
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          YellowHeader(
            padding: const EdgeInsets.all(AlifSpacing.gutterMd).copyWith(
              left: AlifSpacing.pageMargin,
              right: AlifSpacing.pageMargin,
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const SoundToggleButton(),
                    const PoppyEyes.mini(),
                    RoundIconButton(
                      icon: Symbols.lock,
                      iconColor: AlifColors.primary,
                      semanticLabel: 'Parent Dashboard',
                      onPressed: () => AppNav.openParentOnly(
                        context,
                        AppRoutes.parentArea,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AlifSpacing.gutterSm),
                MascotGreeting(
                  childName: child.name,
                  talked: _talked,
                  onTalk: () => setState(() => _talked = true),
                ),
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                StreakCard(child: child),
                const SizedBox(height: AlifSpacing.gutterSm),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Explore & Learn',
                        style: AlifText.headlineMd(color: AlifColors.onPrimary),
                      ),
                    ),
                    Text(
                      'سیکھیں',
                      textDirection: TextDirection.rtl,
                      style: AlifText.urdu(size: 13, color: AlifColors.onPrimary),
                    ),
                  ],
                ),
                const SizedBox(height: AlifSpacing.gutterSm),
                _ModuleGrid(onOpen: _openModule),
                const SizedBox(height: AlifSpacing.gutterSm),
                FeedbackText(_feedback),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ModuleGrid extends StatelessWidget {
  const _ModuleGrid({required this.onOpen});

  final ValueChanged<String> onOpen;

  static const _modules = [
    ModuleInfo(
      title: 'Phonics',
      urdu: 'آوازیں',
      subtitle: 'Letter sounds',
      asset: AlifAssets.cardPhonics,
      background: AlifColors.errorContainer,
      border: AlifColors.coralRed,
      accent: AlifColors.onErrorContainer,
    ),
    ModuleInfo(
      title: 'Writing',
      urdu: 'لکھنے کی مشق',
      subtitle: 'Trace letters',
      asset: AlifAssets.cardWriting,
      background: AlifColors.darkTertiary,
      border: AlifColors.ceruleanBlue,
      accent: AlifColors.onTertiaryContainer,
    ),
    ModuleInfo(
      title: 'Vocabulary',
      urdu: 'ذخیرہ الفاظ',
      subtitle: 'New words',
      asset: AlifAssets.cardVocabulary,
      background: AlifColors.pistachioGreen,
      border: AlifColors.primary,
      accent: AlifColors.onPrimaryContainer,
    ),
    ModuleInfo(
      title: 'Stories',
      urdu: 'کہانیاں',
      subtitle: 'Poems & tales',
      asset: AlifAssets.cardStories,
      background: AlifColors.darkSecondary,
      border: AlifColors.amberOrange,
      accent: AlifColors.onSecondaryContainer,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    Widget card(int i) => ModuleCard(
          info: _modules[i],
          bobDelay: Duration(milliseconds: 300 * i),
          onTap: () => onOpen(_modules[i].title),
        );
    Widget row(int a, int b) => IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: card(a)),
              const SizedBox(width: AlifSpacing.gutterSm),
              Expanded(child: card(b)),
            ],
          ),
        );
    return Column(
      children: [
        row(0, 1),
        const SizedBox(height: AlifSpacing.gutterSm),
        row(2, 3),
        const SizedBox(height: AlifSpacing.gutterSm),
        CameraCard(onTap: () => onOpen('Object Detection Camera')),
      ],
    );
  }
}

/// Streak text for the dashboard card.
String streakLabel(ChildProfile child) => switch (child.streakDays) {
      0 => 'Start a Streak!',
      1 => '1 Day Streak!',
      final n => '$n Day Streak!',
    };
