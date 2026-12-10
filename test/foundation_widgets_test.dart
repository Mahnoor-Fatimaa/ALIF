// Stage 1 checks for the Stitch design-system building blocks.

import 'package:alif/core/theme/alif_colors.dart';
import 'package:alif/core/theme/alif_theme.dart';
import 'package:alif/models/grade.dart';
import 'package:alif/services/app_prefs.dart';
import 'package:alif/services/audio_service.dart';
import 'package:alif/widgets/alif_dialog.dart';
import 'package:alif/widgets/child_form_fields.dart';
import 'package:alif/widgets/feedback_text.dart';
import 'package:alif/widgets/kids_bottom_nav.dart';
import 'package:alif/widgets/parrot_mascot.dart';
import 'package:alif/widgets/poppy_eyes.dart';
import 'package:alif/widgets/screen_shake.dart';
import 'package:alif/widgets/sound_toggle_button.dart';
import 'package:alif/widgets/toy_block.dart';
import 'package:alif/widgets/urdu_letter_backdrop.dart';
import 'package:alif/widgets/yellow_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _host(Widget child, {AudioService? audio}) {
  return AudioScope(
    audio: audio ?? AudioService.silent(),
    child: MaterialApp(
      theme: AlifTheme.light,
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  testWidgets('ToyBlockButton calls onPressed and squashes while pressed',
      (tester) async {
    var taps = 0;
    await tester.pumpWidget(_host(Center(
      child: ToyBlockButton(
        label: 'Start Learning',
        icon: Symbols.play_circle,
        onPressed: () => taps++,
      ),
    )));

    final surface = find.byType(ToyBlockSurface);
    expect(tester.widget<ToyBlockSurface>(surface).pressed, isFalse);

    final gesture =
        await tester.startGesture(tester.getCenter(find.text('Start Learning')));
    await tester.pump();
    expect(tester.widget<ToyBlockSurface>(surface).pressed, isTrue);

    await gesture.up();
    await tester.pumpAndSettle();
    expect(tester.widget<ToyBlockSurface>(surface).pressed, isFalse);
    expect(taps, 1);
  });

  testWidgets('Disabled ToyBlockButton ignores taps', (tester) async {
    await tester.pumpWidget(_host(const Center(
      child: ToyBlockButton(label: 'Login', onPressed: null),
    )));
    await tester.tap(find.text('Login'));
    await tester.pump();
    expect(tester.widget<ToyBlockSurface>(find.byType(ToyBlockSurface)).pressed,
        isFalse);
  });

  testWidgets('AgeChips selects ages 3 to 8', (tester) async {
    var age = 5;
    await tester.pumpWidget(_host(StatefulBuilder(
      builder: (context, setState) => AgeChips(
        selected: age,
        onChanged: (a) => setState(() => age = a),
      ),
    )));
    for (final a in [3, 4, 5, 6, 7, 8]) {
      expect(find.text('$a'), findsOneWidget);
    }
    await tester.tap(find.text('7'));
    await tester.pump();
    expect(age, 7);
  });

  testWidgets('GradeDropdown lists the five Stitch grades', (tester) async {
    Grade? picked;
    await tester.pumpWidget(_host(Padding(
      padding: const EdgeInsets.all(20),
      child: GradeDropdown(
        value: Grade.nurseryKg,
        onChanged: (g) => picked = g,
      ),
    )));
    expect(find.text('Nursery / KG'), findsOneWidget);

    await tester.tap(find.text('Nursery / KG'));
    await tester.pumpAndSettle();
    for (final g in Grade.values) {
      expect(find.text(g.label), findsWidgets);
    }
    await tester.tap(find.text('Grade 2').last);
    await tester.pumpAndSettle();
    expect(picked, Grade.grade2);
  });

  testWidgets('KidsBottomNav reports the tapped tab', (tester) async {
    KidsTab? tapped;
    await tester.pumpWidget(_host(Align(
      alignment: Alignment.bottomCenter,
      child: KidsBottomNav(
        current: KidsTab.home,
        onSelected: (t) => tapped = t,
      ),
    )));
    for (final t in KidsTab.values) {
      expect(find.text(t.label), findsOneWidget);
    }
    await tester.tap(find.text('Profile'));
    expect(tapped, KidsTab.profile);
  });

  testWidgets('Alif dialog returns the chosen action', (tester) async {
    await tester.pumpWidget(_host(Builder(
      builder: (context) => Center(
        child: TextButton(
          onPressed: () async {
            final saved = await showAlifDialog<bool>(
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
            if (context.mounted) {
              showAlifToast(context, saved == true ? 'saved' : 'cancelled');
            }
          },
          child: const Text('open'),
        ),
      ),
    )));

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Save as New Child Profile'), findsOneWidget);

    await tester.tap(find.text('Save Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Save as New Child Profile'), findsNothing);
    expect(find.text('saved'), findsOneWidget);
  });

  testWidgets('Animated decorations render and dispose cleanly',
      (tester) async {
    await tester.pumpWidget(_host(ScreenShake(
      child: Stack(
        children: [
          const Positioned.fill(child: UrduLetterBackdrop()),
          Column(
            children: [
              YellowHeader(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    RoundIconButton.back(onPressed: () {}),
                    const PoppyEyes.header(),
                    const SoundToggleButton(),
                  ],
                ),
              ),
              const Expanded(child: Center(child: ParrotMascot())),
              const FeedbackText('Opening Phonics...'),
            ],
          ),
        ],
      ),
    )));

    // Run the loops for a while, including a parrot kiss and screen shake.
    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.byType(ParrotMascot));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(seconds: 2));
    expect(find.byType(ParrotMascot), findsOneWidget);
    expect(find.text('Opening Phonics...'), findsOneWidget);

    // Replacing the tree must cancel every timer and animation.
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Sound toggle mutes and persists', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await AppPrefs.load();
    final audio = AudioService(prefs);
    expect(audio.soundOn, isTrue);

    await tester.pumpWidget(
      _host(const Center(child: SoundToggleButton()), audio: audio),
    );
    expect(find.bySemanticsLabel('Mute sounds'), findsOneWidget);

    await tester.tap(find.byType(SoundToggleButton));
    await tester.pumpAndSettle();
    expect(audio.soundOn, isFalse);
    expect(prefs.soundOn, isFalse);
    expect(find.bySemanticsLabel('Turn sounds on'), findsOneWidget);
  });

  test('AppPrefs defaults match the Stitch designs', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await AppPrefs.load();
    expect(prefs.onboardingSeen, isFalse);
    expect(prefs.rememberMe, isTrue); // switch is on by default (screen 4)
    expect(prefs.soundOn, isTrue);
    expect(prefs.selectedChildId('u1'), isNull);

    await prefs.setOnboardingSeen();
    await prefs.setSelectedChildId('u1', 'c1');
    expect(prefs.onboardingSeen, isTrue);
    expect(prefs.selectedChildId('u1'), 'c1');
    expect(prefs.selectedChildId('u2'), isNull);
  });

  test('Brand yellow is the rendered #FDCB02', () {
    expect(AlifColors.sunnyYellow, const Color(0xFFFDCB02));
  });
}
