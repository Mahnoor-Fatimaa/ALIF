/// School grade / class options from the Stitch "Grade / Class" dropdown.
///
/// [id] is the value stored in Firestore; [label] is the text shown.
enum Grade {
  playgroup('playgroup', 'Playgroup / Pre-K'),
  nurseryKg('nursery_kg', 'Nursery / KG'),
  grade1('grade_1', 'Grade 1'),
  grade2('grade_2', 'Grade 2'),
  grade3('grade_3', 'Grade 3');

  const Grade(this.id, this.label);

  final String id;
  final String label;

  /// Default selection on Add Child (screen 11).
  static const Grade defaultForNewChild = Grade.nurseryKg;

  static Grade? fromId(String? id) {
    for (final g in values) {
      if (g.id == id) return g;
    }
    return null;
  }
}
