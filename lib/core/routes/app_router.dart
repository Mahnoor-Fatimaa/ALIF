import 'package:flutter/material.dart';

import '../../screens/auth/parent_login_screen.dart';
import '../../screens/auth/parent_signup_screen.dart';
import '../../screens/avatar/customize_avatar_screen.dart';
import '../../screens/child_profile/child_profile_screen.dart';
import '../../screens/home/kids_home_screen.dart';
import '../../screens/manage/edit_child_screen.dart';
import '../../screens/manage/manage_children_screen.dart';
import '../../screens/parental_gate/parental_gate_screen.dart';
import '../../screens/profiles/add_child_screen.dart';
import '../../screens/profiles/choose_child_screen.dart';
import '../../screens/splash/splash_screen.dart';
import '../../models/stories/story_request.dart';
import '../../screens/stories/create_story_screen.dart';
import '../../screens/stories/generating_story_screen.dart';
import '../../screens/stories/saved_stories_screen.dart';
import '../../screens/stories/stories_home_screen.dart';
import '../../screens/stories/story_history_screen.dart';
import '../../screens/stories/story_player_screen.dart';
import '../../screens/stories/story_quiz_screen.dart';
import '../../screens/stories/story_reader_screen.dart';
import '../../screens/welcome/intro_screen.dart';
import '../../screens/welcome/welcome_back_screen.dart';
import '../../state/session_controller.dart';
import '../../state/session_scope.dart';
import '../theme/alif_spacing.dart';
import 'app_routes.dart';

/// Builds every route and enforces the access rules:
///
/// * screens 6–16 need a signed-in parent, otherwise Login (4) opens;
/// * parent-only screens (10, 11, 14, 15, 16) need parent mode, otherwise
///   the Parental Gate (9) opens first and continues to the screen.
class AppRouter {
  AppRouter(this.session);

  final SessionController session;

  static const _publicRoutes = {
    AppRoutes.splash,
    AppRoutes.intro,
    AppRoutes.welcomeBack,
    AppRoutes.login,
    AppRoutes.signUp,
  };

  Route<dynamic> onGenerateRoute(RouteSettings settings) {
    var name = settings.name ?? AppRoutes.splash;
    var args = settings.arguments;

    if (!_publicRoutes.contains(name) && !session.isSignedIn) {
      name = AppRoutes.login;
      args = null;
    } else if (AppRoutes.parentOnly.contains(name) && !session.parentMode) {
      args = GateArgs(next: name, nextArguments: args);
      name = AppRoutes.parentalGate;
    }

    final routeSettings = RouteSettings(name: name, arguments: args);
    final Widget page = switch (name) {
      AppRoutes.splash => const SplashScreen(),
      AppRoutes.intro => const IntroScreen(),
      AppRoutes.welcomeBack => const WelcomeBackScreen(),
      AppRoutes.login => const ParentLoginScreen(),
      AppRoutes.signUp => const ParentSignUpScreen(),
      AppRoutes.chooseChild => const ChooseChildScreen(),
      AppRoutes.parentArea => const ChooseChildScreen.parentArea(),
      AppRoutes.kidsHome => const KidsHomeScreen(),
      AppRoutes.childProfile => const ChildProfileScreen(),
      AppRoutes.parentalGate => ParentalGateScreen(
          args: args is GateArgs
              ? args
              : const GateArgs(next: AppRoutes.parentArea),
        ),
      AppRoutes.addChild => const AddChildScreen(),
      AppRoutes.manageChildren => const ManageChildrenScreen(),
      AppRoutes.editChild => EditChildScreen(childId: args as String),
      AppRoutes.customizeAvatar =>
        CustomizeAvatarScreen(childId: args as String),
      AppRoutes.stories => const StoriesHomeScreen(),
      AppRoutes.savedStories => const SavedStoriesScreen(),
      AppRoutes.storyPlayer => StoryPlayerScreen(storyId: args as String),
      AppRoutes.createStory => const CreateStoryScreen(),
      AppRoutes.generatingStory =>
        GeneratingStoryScreen(request: args as StoryRequest),
      AppRoutes.storyReader => StoryReaderScreen(storyId: args as String),
      AppRoutes.storyHistory => const StoryHistoryScreen(),
      AppRoutes.storyQuiz => StoryQuizScreen(storyId: args as String),
      _ => const SplashScreen(),
    };

    // Login ⇄ Sign up behave like tabs: a quick cross-fade.
    if (name == AppRoutes.login || name == AppRoutes.signUp) {
      return PageRouteBuilder<void>(
        settings: routeSettings,
        transitionDuration: AlifMotion.surfaceEnter,
        reverseTransitionDuration: AlifMotion.surfaceExit,
        pageBuilder: (_, _, _) => page,
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      );
    }
    return MaterialPageRoute<dynamic>(
      settings: routeSettings,
      builder: (_) => page,
    );
  }
}

/// The agreed navigation flows, in one place.
abstract final class AppNav {
  /// After login / sign-up: Choose a Child becomes the root screen.
  static void toChooseChildRoot(BuildContext context) {
    Navigator.of(context)
        .pushNamedAndRemoveUntil(AppRoutes.chooseChild, (_) => false);
  }

  /// Log out, or a session that has ended: back to Login.
  static void toLoginRoot(BuildContext context) {
    Navigator.of(context).pushNamedAndRemoveUntil(AppRoutes.login, (_) => false);
  }

  /// A child was tapped on 6 or 10: select them, leave parent mode and
  /// open Kids Home above Choose a Child.
  static Future<void> openKidsHome(BuildContext context, String childId) async {
    final navigator = Navigator.of(context);
    await SessionScope.read(context).selectChild(childId);
    navigator.pushNamedAndRemoveUntil(
      AppRoutes.kidsHome,
      ModalRoute.withName(AppRoutes.chooseChild),
    );
  }

  /// Opens a parent-only screen; the router puts the Parental Gate in
  /// front of it when parent mode is off.
  static Future<T?> openParentOnly<T>(
    BuildContext context,
    String route, {
    Object? arguments,
  }) async {
    // The router builds untyped routes, so cast the popped result here.
    final result =
        await Navigator.of(context).pushNamed(route, arguments: arguments);
    return result is T ? result : null;
  }

  /// Add Child finished (screen 13 "Done"): the parent area, above
  /// Choose a Child.
  static void toParentAreaAfterAdd(BuildContext context) {
    Navigator.of(context).pushNamedAndRemoveUntil(
      AppRoutes.parentArea,
      ModalRoute.withName(AppRoutes.chooseChild),
    );
  }
}
