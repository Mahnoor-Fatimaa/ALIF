// Stage 2 flow tests: the 16 Module 1 screens and their navigation, run
// against the in-memory demo backend (no Firebase).

import 'dart:math';

import 'package:alif/app.dart';
import 'package:alif/models/custom_avatar.dart';
import 'package:alif/screens/parental_gate/parental_gate_screen.dart';
import 'package:alif/services/app_prefs.dart';
import 'package:alif/services/audio_service.dart';
import 'package:alif/services/demo/demo_backend.dart';
import 'package:alif/state/session_controller.dart';
import 'package:alif/widgets/custom_avatar_painter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Harness {
  _Harness(this.demo, this.session, this.prefs);
  final DemoBackend demo;
  final SessionController session;
  final AppPrefs prefs;
}

/// Starts the app the way `main()` does, on a 390×844 phone, with the
/// system "reduce motion" setting on so looping animations stay still.
Future<_Harness> _launch(
  WidgetTester tester, {
  bool onboardingSeen = false,
  bool signedIn = false,
  bool rememberMe = true,
}) async {
  tester.view
    ..physicalSize = const Size(1170, 2532)
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

  SharedPreferences.setMockInitialValues({
    'onboardingSeen': onboardingSeen,
    'rememberMe': rememberMe,
  });
  // Plugins and the pre-launch sign-in run in real time; the session is
  // created in the test's fake-time zone so its listeners follow pumps.
  late AppPrefs prefs;
  late DemoBackend demo;
  await tester.runAsync(() async {
    prefs = await AppPrefs.load();
    demo = DemoBackend(latency: Duration.zero);
    if (signedIn) {
      await demo.auth.signIn(
        email: DemoBackend.demoEmail,
        password: DemoBackend.demoPassword,
      );
    }
  });
  final session = SessionController(
    prefs: prefs,
    auth: demo.auth,
    children: demo.children,
  );
  await session.start();
  final h = _Harness(demo, session, prefs);
  await tester.pumpWidget(
    AlifApp(session: h.session, audio: AudioService.silent()),
  );
  await tester.pump();
  return h;
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await _settle(tester);
}

/// Splash (2s) → Welcome back (2.5s) → next screen.
Future<void> _passSplashAndWelcomeBack(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 2));
  await _settle(tester);
  expect(find.byType(Image), findsWidgets); // the parrot on screen 3
  await tester.pump(const Duration(milliseconds: 2600));
  await _settle(tester);
}

/// Opens Sarah's Kids Home from Choose a Child.
Future<void> _openSarah(WidgetTester tester) async {
  await tester.tap(find.text('Tap to Play').first);
  await tester.pump(const Duration(milliseconds: 500));
  await _settle(tester);
  expect(find.text('Hi Sarah!'), findsOneWidget);
}

/// Solves whatever question the Parental Gate shows.
Future<void> _solveGate(WidgetTester tester) async {
  expect(find.text('Quick Parent Check'), findsOneWidget);
  final question =
      tester.widget<Text>(find.byKey(const ValueKey('gate-question'))).data!;
  final m = RegExp(r'(\d+) ([×+]) (\d+)').firstMatch(question)!;
  final a = int.parse(m[1]!), b = int.parse(m[3]!);
  final answer = m[2] == '×' ? a * b : a + b;
  await tester.enterText(find.byType(TextField), '$answer');
  await _tap(tester, find.text('Unlock Dashboard'));
}

void main() {
  testWidgets('first launch: splash → intro → login → sign up → empty family',
      (tester) async {
    final h = await _launch(tester);

    // 1 — Splash
    expect(find.text('Alif'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await _settle(tester);

    // 2 — Intro
    expect(find.text('Start Learning'), findsOneWidget);
    await _tap(tester, find.text('Start Learning'));
    expect(h.prefs.onboardingSeen, isTrue);

    // 4 — Login, then the Sign up tab (5)
    expect(find.text('Welcome back, Parent! Log in below.'), findsOneWidget);
    await _tap(tester, find.text('Sign up'));
    expect(find.text('Join Alif, Parent! Sign up below.'), findsOneWidget);

    // Validation
    await _tap(tester, find.text('Sign up').last);
    expect(find.text("Please enter the parent's name."), findsOneWidget);

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'Bilal Ahmed');
    await tester.enterText(fields.at(1), 'bilal@example.com');
    await tester.enterText(fields.at(2), 'secret1');
    await tester.enterText(fields.at(3), 'secret1');
    await _tap(tester, find.text('Sign up').last);

    // 6 — Choose a Child, empty state, parent mode on
    expect(find.text('Choose a Child'), findsOneWidget);
    expect(find.text('No child profiles yet'), findsOneWidget);
    expect(find.text('0 / 5 Profiles'), findsOneWidget);
    expect(find.text('Bilal Ahmed · Family Space'), findsOneWidget);
    expect(find.text('Add Child'), findsOneWidget);
    expect(h.session.parentMode, isTrue);
    // No back button: Choose a Child is the root.
    expect(find.byTooltip('Back'), findsNothing);
  });

  testWidgets('login validates and shows the demo error for a wrong password',
      (tester) async {
    await _launch(tester, onboardingSeen: true);
    await _passSplashAndWelcomeBack(tester);

    expect(find.text('Welcome back, Parent! Log in below.'), findsOneWidget);
    await _tap(tester, find.text('Login').last);
    expect(find.text('Please enter a valid parent email.'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), DemoBackend.demoEmail);
    await tester.enterText(find.byType(TextField).at(1), 'wrong-password');
    await _tap(tester, find.text('Login').last);
    expect(find.text('Choose a Child'), findsNothing);

    await tester.enterText(
      find.byType(TextField).at(1),
      DemoBackend.demoPassword,
    );
    await _tap(tester, find.text('Login').last);
    expect(find.text('Choose a Child'), findsOneWidget);
    expect(find.text('3 / 5 Profiles'), findsOneWidget);
  });

  testWidgets('returning user: splash → welcome back → 6 → Kids Home → 8',
      (tester) async {
    final h = await _launch(tester, onboardingSeen: true, signedIn: true);
    await _passSplashAndWelcomeBack(tester);

    expect(find.text('Choose a Child'), findsOneWidget);
    expect(find.text('Ayesha Khan · Family Space'), findsOneWidget);
    expect(find.text('Tap to Play'), findsNWidgets(3));
    expect(h.session.parentMode, isFalse); // fresh launch: parent mode off

    // 7 — Kids Home
    await _openSarah(tester);
    expect(h.session.selectedChild?.name, 'Sarah');
    expect(find.text('5 Day Streak!'), findsOneWidget);
    expect(find.text('+20 Stars'), findsOneWidget);

    // Tapping the parrot changes its line
    await _tap(
      tester,
      find.bySemanticsLabel('Tap the parrot to hear your welcome greeting'),
    );
    expect(
      find.text('Chirp! Ready for Phonics, Writing, or Stories, Sarah?'),
      findsOneWidget,
    );

    // A module card shows its message
    await _tap(tester, find.text('Phonics'));
    expect(find.text('Opening Phonics...'), findsOneWidget);

    // 8 — Child Profile tab
    await _tap(tester, find.text('Profile'));
    expect(find.text("Sarah's Profile"), findsOneWidget);
    expect(find.text('6 Years'), findsOneWidget);
    expect(find.text('My Avatar'), findsOneWidget);

    // Home tab returns to Kids Home
    // (Kids Home is still scrolled down to the module cards.)
    await _tap(tester, find.text('Home'));
    expect(find.text("Sarah's Profile"), findsNothing);
    expect(find.text('Explore & Learn'), findsOneWidget);
  });

  testWidgets('remember me off: the parent must log in again', (tester) async {
    final h = await _launch(
      tester,
      onboardingSeen: true,
      signedIn: true,
      rememberMe: false,
    );
    expect(h.session.isSignedIn, isFalse);
    await _passSplashAndWelcomeBack(tester);
    expect(find.text('Welcome back, Parent! Log in below.'), findsOneWidget);
  });

  testWidgets('Kids Home lock → Parental Gate → parent area → log out',
      (tester) async {
    final h = await _launch(tester, onboardingSeen: true, signedIn: true);
    await _passSplashAndWelcomeBack(tester);
    await _openSarah(tester);

    await _tap(tester, find.byIcon(Symbols.lock));
    expect(find.text('Grown-Ups Only'), findsOneWidget);

    // A wrong answer keeps the gate locked
    await tester.enterText(find.byType(TextField), '1');
    await _tap(tester, find.text('Unlock Dashboard'));
    expect(
      find.text('Not quite — try again or tap New for another question.'),
      findsOneWidget,
    );
    expect(h.session.parentMode, isFalse);

    // "New" gives another question
    final before =
        tester.widget<Text>(find.byKey(const ValueKey('gate-question'))).data;
    await _tap(tester, find.text('New'));
    final after =
        tester.widget<Text>(find.byKey(const ValueKey('gate-question'))).data;
    expect(after, isNot(before));

    await _solveGate(tester);

    // 10 — parent area with Log out
    expect(h.session.parentMode, isTrue);
    expect(find.text('Choose a Child'), findsOneWidget);
    expect(find.text('Log out'), findsOneWidget);

    await _tap(tester, find.text('Log out'));
    expect(find.text('Log out?'), findsOneWidget);
    await _tap(tester, find.text('Log out').last);

    expect(h.session.isSignedIn, isFalse);
    expect(find.text('Welcome back, Parent! Log in below.'), findsOneWidget);
    expect(find.byTooltip('Back to parrot welcome'), findsNothing);
  });

  testWidgets('a child on screen 6 cannot reach Manage without the gate',
      (tester) async {
    await _launch(tester, onboardingSeen: true, signedIn: true);
    await _passSplashAndWelcomeBack(tester);

    await _tap(tester, find.text('Manage'));
    expect(find.text('Quick Parent Check'), findsOneWidget);

    // Back from the gate returns to 6, still locked
    await _tap(tester, find.byTooltip('Back'));
    expect(find.text('Choose a Child'), findsOneWidget);

    await _tap(tester, find.text('Add Child'));
    expect(find.text('Quick Parent Check'), findsOneWidget);
    await _solveGate(tester);
    expect(find.text('Add a Child Profile'), findsOneWidget);
  });

  testWidgets('add a child: 11 → 12 → 13 → parent area', (tester) async {
    final h = await _launch(tester, onboardingSeen: true, signedIn: true);
    await _passSplashAndWelcomeBack(tester);
    h.session.unlockParentMode();
    await _settle(tester);

    await _tap(tester, find.text('Add Child'));
    expect(find.text('Add a Child Profile'), findsOneWidget);
    expect(find.text('Sarah · Age 6'), findsOneWidget);

    // Name is required
    await _tap(tester, find.text('Save Child Profile'));
    expect(find.text("Please enter your child's name."), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Hamza');
    await _tap(tester, find.text('7'));
    await _tap(tester, find.text('Save Child Profile'));

    // 12 — confirm
    expect(find.text('Save as New Child Profile'), findsOneWidget);
    await _tap(tester, find.text('Save Profile'));

    // 13 — success
    expect(find.text('Child Profile Added Successfully!'), findsOneWidget);
    await _tap(tester, find.text('Done'));

    // 10 — parent area, with the new child
    expect(find.text('Log out'), findsOneWidget);
    expect(find.text('4 / 5 Profiles'), findsOneWidget);
    final hamza = h.session.childList.last;
    expect((hamza.name, hamza.age), ('Hamza', 7));

    // Back goes to Choose a Child (the root), not to the form
    await _tap(tester, find.byTooltip('Back'));
    expect(find.text('Log out'), findsNothing);
    expect(find.text('Choose a Child'), findsOneWidget);
  });

  testWidgets('manage: edit a child, customize the avatar, delete a child',
      (tester) async {
    final h = await _launch(tester, onboardingSeen: true, signedIn: true);
    await _passSplashAndWelcomeBack(tester);
    h.session.unlockParentMode();
    await _settle(tester);

    // 14 — Manage Children
    await _tap(tester, find.text('Manage'));
    expect(find.text('Manage Children'), findsOneWidget);
    expect(find.text('Zara'), findsOneWidget);

    // 15 — edit Sarah
    await _tap(tester, find.bySemanticsLabel("Edit Sarah's profile"));
    expect(find.text("Sarah's Profile"), findsOneWidget);
    expect(find.text('Choose Avatar'), findsOneWidget);

    // 16 — Avatar Builder via Custom
    await _tap(tester, find.text('Custom'));
    expect(find.text('Customize Avatar'), findsOneWidget);
    expect(find.text('Girl · Curly · Happy · Kurta'), findsOneWidget);
    await _tap(tester, find.text('Boy'));
    await _tap(tester, find.text('Cool'));
    expect(find.text('Boy · Curly · Cool · Kurta'), findsOneWidget);
    await _tap(tester, find.text('Save Avatar'));
    expect(find.text('Avatar saved! (Boy, Curly, Cool)'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await _settle(tester);

    // Back on 15 with the custom avatar selected; rename and save
    expect(find.text('Choose Avatar'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Sara');
    await _tap(tester, find.text('Save Changes'));

    expect(find.text('Manage Children'), findsOneWidget);
    expect(find.text('Saved! Sara (Custom avatar) updated.'), findsOneWidget);
    final sara = h.session.childById('demo-sarah')!;
    expect(sara.name, 'Sara');
    expect(sara.avatar.label, 'Custom');

    // Delete Zara: cancel first, then confirm
    await _tap(tester, find.bySemanticsLabel("Delete Zara's profile"));
    expect(find.text('Delete Zara?'), findsOneWidget);
    await _tap(tester, find.text('Cancel'));
    expect(h.session.childList.length, 3);

    await _tap(tester, find.bySemanticsLabel("Delete Zara's profile"));
    await _tap(tester, find.text('Delete'));
    expect(find.text("Zara's profile was removed."), findsOneWidget);
    expect(find.text('2 / 5 Profiles'), findsOneWidget);
    expect(h.session.childList.map((c) => c.name), ['Sara', 'Ayaan']);
  });

  group('logic', () {
    test('gate questions have correct answers', () {
      final rng = Random(7);
      for (var i = 0; i < 200; i++) {
        final q = GateQuestion.random(rng);
        final m = RegExp(r'^(\d+) ([×+]) (\d+) = \?$').firstMatch(q.text)!;
        final a = int.parse(m[1]!), b = int.parse(m[3]!);
        expect(q.answer, m[2] == '×' ? a * b : a + b);
      }
      for (final q in GateQuestion.designPool) {
        expect(q.answer, greaterThan(30));
      }
    });

    test('custom avatar round-trips through a map', () {
      const a = CustomAvatar(
        gender: AvatarGender.boy,
        hair: AvatarHair.wavy,
        expression: AvatarExpression.silly,
        clothes: AvatarClothes.hoodie,
      );
      expect(CustomAvatar.fromMap(a.toMap()), a);
      expect(a.summary, 'Boy · Wavy · Silly · Hoodie');
    });

    test('svgPath parses the design paths', () {
      final p = svgPath('M30 44 Q30 22 60 22 Q90 22 90 44 L92 84 L28 84 Z');
      final b = p.getBounds();
      expect(b.left, closeTo(28, 0.01));
      expect(b.right, closeTo(92, 0.01));
      expect(b.bottom, closeTo(84, 0.01));
    });
  });
}
