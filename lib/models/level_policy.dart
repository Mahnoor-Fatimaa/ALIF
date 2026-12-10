/// Decides the starting level and the info message shown on "Add a Child".
///
/// For now every new child starts at Level 1 — levels are NOT raised
/// automatically from age. Update this single file when the real level
/// rules are defined.
abstract final class LevelPolicy {
  static const int minAge = 3;
  static const int maxAge = 8;
  static const List<int> ages = [3, 4, 5, 6, 7, 8];

  static int startingLevel(int age) => 1;

  static String startingMessage(int age) {
    final level = startingLevel(age);
    if (age <= 4) {
      // Wording taken from the M4 mockup.
      return 'Age $age starts at Level $level with picture-first activities';
    }
    if (age <= 6) {
      return 'Age $age starts at Level $level with letter and sound activities';
    }
    return 'Age $age starts at Level $level with word-building activities';
  }
}
