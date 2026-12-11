/// Route names for the Module 1 screens. The Stitch screen number is noted
/// for each; screens 6/10, 8/15 and 11–13 share code but not purpose.
abstract final class AppRoutes {
  /// Screen 1: splash, shown on every launch.
  static const splash = '/';

  /// Screen 2: first-launch intro ("Start Learning").
  static const intro = '/intro';

  /// Screen 3: returning-user welcome (moves on by itself).
  static const welcomeBack = '/welcome-back';

  /// Screen 4: parent login.
  static const login = '/login';

  /// Screen 5: parent sign-up.
  static const signUp = '/sign-up';

  /// Screen 6: choose a child (child-facing).
  static const chooseChild = '/children';

  /// Screen 7: Kids Home, the child's learning dashboard.
  static const kidsHome = '/home';

  /// Screen 8: the selected child's profile (read-only).
  static const childProfile = '/home/profile';

  /// Screen 9: Parental Gate. Argument: [GateArgs].
  static const parentalGate = '/parental-gate';

  /// Screen 10: parent area (parent-only).
  static const parentArea = '/parent';

  /// Screens 11–13: add a child, with confirm and success dialogs
  /// (parent-only).
  static const addChild = '/parent/add-child';

  /// Screen 14: manage children (parent-only).
  static const manageChildren = '/parent/children';

  /// Screen 15: edit a child (parent-only). Argument: the child's id.
  static const editChild = '/parent/children/edit';

  /// Screen 16: customize avatar (parent-only). Argument: the child's id.
  static const customizeAvatar = '/parent/children/avatar';

  // ── Module 6: Stories & Poems (child-facing) ─────────────────────────
  /// Stories & Poems landing (Stitch `alif_stories_poems`).
  static const stories = '/stories';

  /// Saved Stories library (Stitch `alif_saved_stories`).
  static const savedStories = '/stories/saved';

  /// Story video player (Stitch `alif_story_video_player`).
  /// Argument: the library item's id.
  static const storyPlayer = '/stories/player';

  /// Create AI Story (Stitch `alif_create_ai_story`).
  static const createStory = '/stories/create';

  /// Generating story (Stitch `alif_generating_story`).
  /// Argument: a `StoryRequest`.
  static const generatingStory = '/stories/generating';

  /// Story reader (Stitch `alif_ai_story_reader_1`/`_2`).
  /// Argument: the story's id in the selected child's history.
  static const storyReader = '/stories/reader';

  /// My Stories: the child's created stories (Stitch `alif_ai_story_history`).
  static const storyHistory = '/stories/history';

  /// Story quiz (Stitch `alif_story_quiz_1`/`_2`).
  /// Argument: the story's id in the selected child's history.
  static const storyQuiz = '/stories/quiz';

  /// Screens only a verified grown-up may open.
  static const parentOnly = {
    parentArea,
    addChild,
    manageChildren,
    editChild,
    customizeAvatar,
  };
}

/// Where the Parental Gate continues once it is solved.
class GateArgs {
  const GateArgs({required this.next, this.nextArguments});

  /// A route in [AppRoutes.parentOnly].
  final String next;
  final Object? nextArguments;
}
