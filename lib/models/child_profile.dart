import 'child_avatar.dart';
import 'grade.dart';

/// A child under a parent account
/// (`users/{uid}/children/{childId}` in Firestore from Stage 4).
class ChildProfile {
  const ChildProfile({
    required this.id,
    required this.name,
    required this.age,
    required this.grade,
    this.avatar = ChildAvatar.initial,
    this.stars = 0,
    this.streakDays = 0,
    required this.createdAt,
  });

  final String id;
  final String name;
  final int age;
  final Grade grade;
  final ChildAvatar avatar;
  final int stars;
  final int streakDays;
  final DateTime createdAt;

  /// "Age 6 · Grade 1", as on the profile header and Manage Children rows.
  String get ageAndGrade => 'Age $age · ${grade.label}';

  ChildProfile copyWith({
    String? name,
    int? age,
    Grade? grade,
    ChildAvatar? avatar,
  }) {
    return ChildProfile(
      id: id,
      name: name ?? this.name,
      age: age ?? this.age,
      grade: grade ?? this.grade,
      avatar: avatar ?? this.avatar,
      stars: stars,
      streakDays: streakDays,
      createdAt: createdAt,
    );
  }

  Map<String, Object?> toMap() => {
        'name': name,
        'age': age,
        'grade': grade.id,
        'avatar': avatar.toMap(),
        'stars': stars,
        'streakDays': streakDays,
        'createdAt': createdAt.toIso8601String(),
      };

  factory ChildProfile.fromMap(String id, Map<String, Object?> map) {
    return ChildProfile(
      id: id,
      name: map['name'] as String? ?? '',
      age: (map['age'] as num?)?.toInt() ?? 5,
      grade: Grade.fromId(map['grade'] as String?) ?? Grade.defaultForNewChild,
      avatar: ChildAvatar.fromMap(
        (map['avatar'] as Map?)?.cast<String, Object?>(),
      ),
      stars: (map['stars'] as num?)?.toInt() ?? 0,
      streakDays: (map['streakDays'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.tryParse(map['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

/// What the parent enters on Add Child (screen 11).
class NewChild {
  const NewChild({required this.name, required this.age, required this.grade});

  final String name;
  final int age;
  final Grade grade;
}
