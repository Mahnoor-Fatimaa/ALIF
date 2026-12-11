// Module 6 (Stories & Poems) tests: navigation from Kids Home, the Saved
// Stories library, the video player and the per-child story marks.

import 'package:alif/app.dart';
import 'package:alif/models/stories/story_video.dart';
import 'package:alif/screens/home/kids_home_screen.dart';
import 'package:alif/screens/stories/stories_home_screen.dart';
import 'package:alif/services/app_prefs.dart';
import 'package:alif/services/audio_service.dart';
import 'package:alif/services/demo/demo_backend.dart';
import 'package:alif/services/stories/stories_scope.dart';
import 'package:alif/services/stories/story_flags.dart';
import 'package:alif/services/stories/story_library.dart';
import 'package:alif/state/session_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A library with no bundled videos, like the real catalog today.
class _FakeLibrary implements StoryLibrary {
  _FakeLibrary(this.items);
  final List<StoryVideo> items;

  @override
  Future<List<StoryVideo>> loadAll() async => items;
}

const _items = [
  StoryVideo(id: 'a', title: 'چالاک طوطا', kind: StoryKind.story, duration: Duration(minutes: 3)),
  StoryVideo(id: 'b', title: 'ننھا ستارہ', kind: StoryKind.poem, duration: Duration(minutes: 2)),
  StoryVideo(id: 'c', title: 'خرگوش اور سیب', kind: StoryKind.story, duration: Duration(minutes: 4)),
];

/// Launches the app signed in and opens Sarah's Kids Home.
Future<SessionController> _launchToKidsHome(
  WidgetTester tester, {
  StoriesServices? stories,
  Size logicalSize = const Size(390, 844),
}) async {
  tester.view
    ..physicalSize = logicalSize * 3
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

  SharedPreferences.setMockInitialValues({'onboardingSeen': true});
  late AppPrefs prefs;
  late DemoBackend demo;
  await tester.runAsync(() async {
    prefs = await AppPrefs.load();
    demo = DemoBackend(latency: Duration.zero);
    await demo.auth.signIn(
      email: DemoBackend.demoEmail,
      password: DemoBackend.demoPassword,
    );
  });
  final session = SessionController(
    prefs: prefs,
    auth: demo.auth,
    children: demo.children,
  );
  await session.start();
  await tester.pumpWidget(
    AlifApp(
      session: session,
      audio: AudioService.silent(),
      stories: stories ?? StoriesServices.ephemeral(library: _FakeLibrary(_items)),
    ),
  );
  // Splash (2s) → Welcome back (2.5s) → Choose a Child → Sarah.
  await tester.pump(const Duration(seconds: 2));
  await _settle(tester);
  await tester.pump(const Duration(milliseconds: 2600));
  await _settle(tester);
  await tester.tap(find.text('Tap to Play').first);
  await tester.pump(const Duration(milliseconds: 500));
  await _settle(tester);
  expect(find.text('Hi Sarah!'), findsOneWidget);
  return session;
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

void main() {
  testWidgets('Kids Home Stories card opens Stories & Poems; back returns',
      (tester) async {
    await _launchToKidsHome(tester);

    await _tap(tester, find.text('Stories'));
    expect(find.text('Stories & Poems'), findsOneWidget);
    expect(find.text('کہانیاں اور نظمیں'), findsOneWidget);
    expect(find.text('Saved Stories'), findsOneWidget);
    expect(find.text('Create Your Own Story'), findsOneWidget);
    expect(find.text('AI Stories Bank'), findsOneWidget);
    // Only the first two library items preview on the landing screen.
    expect(find.text('چالاک طوطا'), findsOneWidget);
    expect(find.text('ننھا ستارہ'), findsOneWidget);
    expect(find.text('خرگوش اور سیب'), findsNothing);
    expect(find.text('Story · 3 min'), findsOneWidget);
    expect(find.text('Poem · 2 min'), findsOneWidget);

    await _tap(tester, find.bySemanticsLabel('واپس جائیں'));
    expect(find.byType(StoriesHomeScreen), findsNothing);
    expect(find.byType(KidsHomeScreen), findsOneWidget);
    // Kids Home is a lazy ListView scrolled down to the Stories card; its
    // greeting header comes back into the tree when scrolled to the top.
    await tester.scrollUntilVisible(
      find.text('Hi Sarah!'),
      -300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Hi Sarah!'), findsOneWidget);
  });

  testWidgets('See All opens Saved Stories with every library item',
      (tester) async {
    await _launchToKidsHome(tester);
    await _tap(tester, find.text('Stories'));

    await _tap(tester, find.text('See All').first);
    expect(find.text('محفوظ کہانیاں'), findsOneWidget);
    for (final item in _items) {
      expect(find.text(item.title), findsOneWidget);
    }
    expect(find.textContaining('۳ منٹ'), findsOneWidget);
    expect(find.textContaining('۲ منٹ'), findsOneWidget);
  });

  testWidgets('player shows "coming soon" without a video and switches items',
      (tester) async {
    await _launchToKidsHome(tester);
    await _tap(tester, find.text('Stories'));
    await _tap(tester, find.text('See All').first);

    await _tap(tester, find.text('چالاک طوطا'));
    expect(find.text('ویڈیو کہانی'), findsOneWidget);
    expect(find.text('یہ ویڈیو جلد آ رہی ہے'), findsOneWidget);
    expect(find.text('00:00 / 03:00'), findsOneWidget);
    expect(find.text('مزید کہانیاں'), findsOneWidget);
    // The other two items are listed below the player.
    expect(find.text('ننھا ستارہ'), findsOneWidget);
    expect(find.text('خرگوش اور سیب'), findsOneWidget);

    // Picking another item updates the player in place.
    await _tap(tester, find.text('خرگوش اور سیب'));
    expect(find.text('00:00 / 04:00'), findsOneWidget);
    expect(find.textContaining('۴ منٹ'), findsOneWidget);
    // …and the previous item moves into the list.
    expect(find.text('چالاک طوطا'), findsOneWidget);

    // Back returns to Saved Stories.
    await _tap(tester, find.bySemanticsLabel('واپس جائیں'));
    expect(find.text('محفوظ کہانیاں'), findsOneWidget);
  });

  testWidgets('like and save chips are remembered per child', (tester) async {
    final stories = StoriesServices.ephemeral(library: _FakeLibrary(_items));
    final session = await _launchToKidsHome(tester, stories: stories);
    await _tap(tester, find.text('Stories'));
    await _tap(tester, find.text('چالاک طوطا'));

    final childId = session.selectedChild!.id;
    expect(stories.flags.isSet(childId, StoryFlag.liked, 'a'), isFalse);
    await _tap(tester, find.bySemanticsLabel('پسند'));
    await _tap(tester, find.bySemanticsLabel('محفوظ'));
    expect(stories.flags.isSet(childId, StoryFlag.liked, 'a'), isTrue);
    expect(stories.flags.isSet(childId, StoryFlag.saved, 'a'), isTrue);
    // Another child's marks are untouched.
    expect(stories.flags.isSet('someone-else', StoryFlag.liked, 'a'), isFalse);
  });

  for (final size in const [Size(360, 640), Size(800, 1280)]) {
    testWidgets('Stories screens lay out without overflow at ${size.width.toInt()}x${size.height.toInt()}',
        (tester) async {
      // A long title stresses the Urdu title and meta rows.
      const longItems = [
        ..._items,
        StoryVideo(
          id: 'long',
          title: 'بہت لمبے نام والی ایک پیاری سی کہانی جو کبھی ختم نہ ہو',
          kind: StoryKind.story,
          duration: Duration(minutes: 12),
        ),
      ];
      await _launchToKidsHome(
        tester,
        logicalSize: size,
        stories: StoriesServices.ephemeral(library: _FakeLibrary(longItems)),
      );
      // Every screen is checked for layout errors (e.g. RenderFlex overflow).
      expect(tester.takeException(), isNull, reason: 'Kids Home');
      await _tap(tester, find.text('Stories'));
      expect(find.text('Stories & Poems'), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'Stories & Poems');
      await _tap(tester, find.text('See All').first);
      expect(find.text('محفوظ کہانیاں'), findsOneWidget);
      await tester.scrollUntilVisible(find.text(longItems.last.title), 300,
          scrollable: find.byType(Scrollable).first);
      expect(tester.takeException(), isNull, reason: 'Saved Stories');
      await _tap(tester, find.text(longItems.last.title));
      expect(find.text('ویڈیو کہانی'), findsOneWidget);
      expect(find.text('00:00 / 12:00'), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'Story player');
    });
  }

  test('story marks persist in SharedPreferences per child', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final flags = StoryFlags(persist: prefs);
    expect(await flags.toggle('kid1', StoryFlag.bookmarked, 's1'), isTrue);
    expect(await flags.toggle('kid1', StoryFlag.liked, 'v1'), isTrue);

    final reloaded = StoryFlags(persist: prefs);
    expect(reloaded.isSet('kid1', StoryFlag.bookmarked, 's1'), isTrue);
    expect(reloaded.isSet('kid1', StoryFlag.liked, 'v1'), isTrue);
    expect(reloaded.isSet('kid2', StoryFlag.liked, 'v1'), isFalse);

    expect(await reloaded.toggle('kid1', StoryFlag.liked, 'v1'), isFalse);
    expect(StoryFlags(persist: prefs).isSet('kid1', StoryFlag.liked, 'v1'), isFalse);
  });

  testWidgets('bundled catalog lists the six titles, none playable yet',
      (tester) async {
    late List<StoryVideo> items;
    await tester.runAsync(() async {
      items = await AssetStoryLibrary().loadAll();
    });
    expect(items.map((v) => v.title), [
      'چالاک طوطا',
      'ننھا ستارہ',
      'خرگوش اور سیب',
      'بارش کا گیت',
      'بھالو اور شہد',
      'چُست لومڑی',
    ]);
    // No video files are bundled yet, so nothing claims to play offline.
    expect(items.where((v) => v.isPlayable), isEmpty);
  });
}
