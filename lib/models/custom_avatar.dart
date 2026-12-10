/// Options of the Customize Avatar builder (screen 16).
///
/// Each enum's [name] is the value stored in Firestore; [label] is shown.
enum AvatarGender {
  girl('Girl'),
  boy('Boy');

  const AvatarGender(this.label);
  final String label;
}

enum AvatarHair {
  curly('Curly'),
  straight('Straight'),
  wavy('Wavy'),
  short('Short');

  const AvatarHair(this.label);
  final String label;
}

enum AvatarExpression {
  happy('Happy'),
  excited('Excited'),
  cool('Cool'),
  silly('Silly');

  const AvatarExpression(this.label);
  final String label;
}

enum AvatarClothes {
  kurta('Kurta'),
  tee('Tee'),
  hoodie('Hoodie'),
  tunic('Tunic');

  const AvatarClothes(this.label);
  final String label;
}

T _byName<T extends Enum>(List<T> values, Object? name, T fallback) {
  for (final v in values) {
    if (v.name == name) return v;
  }
  return fallback;
}

/// A drawn avatar built from the four option groups.
class CustomAvatar {
  const CustomAvatar({
    this.gender = AvatarGender.girl,
    this.hair = AvatarHair.curly,
    this.expression = AvatarExpression.happy,
    this.clothes = AvatarClothes.kurta,
  });

  final AvatarGender gender;
  final AvatarHair hair;
  final AvatarExpression expression;
  final AvatarClothes clothes;

  /// "Girl · Curly · Happy · Kurta", as shown under the builder title.
  String get summary =>
      '${gender.label} · ${hair.label} · ${expression.label} · ${clothes.label}';

  CustomAvatar copyWith({
    AvatarGender? gender,
    AvatarHair? hair,
    AvatarExpression? expression,
    AvatarClothes? clothes,
  }) {
    return CustomAvatar(
      gender: gender ?? this.gender,
      hair: hair ?? this.hair,
      expression: expression ?? this.expression,
      clothes: clothes ?? this.clothes,
    );
  }

  Map<String, Object?> toMap() => {
        'gender': gender.name,
        'hair': hair.name,
        'expression': expression.name,
        'clothes': clothes.name,
      };

  factory CustomAvatar.fromMap(Map<String, Object?> map) => CustomAvatar(
        gender: _byName(AvatarGender.values, map['gender'], AvatarGender.girl),
        hair: _byName(AvatarHair.values, map['hair'], AvatarHair.curly),
        expression: _byName(
          AvatarExpression.values,
          map['expression'],
          AvatarExpression.happy,
        ),
        clothes:
            _byName(AvatarClothes.values, map['clothes'], AvatarClothes.kurta),
      );

  @override
  bool operator ==(Object other) =>
      other is CustomAvatar &&
      other.gender == gender &&
      other.hair == hair &&
      other.expression == expression &&
      other.clothes == clothes;

  @override
  int get hashCode => Object.hash(gender, hair, expression, clothes);
}
