/// The choices on Create AI Story (Stitch `alif_create_ai_story`), in the
/// design's order. Labels are the design's Urdu and English labels.
library;

/// 1. Character (کردار چُنیں).
enum StoryCharacter {
  parrot('طوطا', 'Parrot', 'assets/images/stories/clever_parrot.jpg'),
  rabbit('خرگوش', 'Rabbit', 'assets/images/stories/rabbit_apple.jpg'),
  fox('لومڑی', 'Fox', 'assets/images/stories/fox.jpg'),
  bear('بھالو', 'Bear', 'assets/images/stories/bear.jpg');

  const StoryCharacter(this.urdu, this.english, this.image);

  final String urdu;
  final String english;

  /// Tile artwork; a placeholder shows until the file is added.
  final String image;
}

/// 2. Colors (رنگ چُنیں).
enum StoryColor {
  yellow('پیلا', 'Yellow'),
  green('سبز', 'Green'),
  blue('نیلا', 'Blue'),
  red('لال', 'Red');

  const StoryColor(this.urdu, this.english);

  final String urdu;
  final String english;
}

/// 3. Story Theme (موضوع چُنیں).
enum StoryTheme {
  adventure('سفر', 'Adventure'),
  friendship('دوستی', 'Friendship'),
  nature('باغ', 'Nature'),
  bedtime('رات', 'Bedtime');

  const StoryTheme(this.urdu, this.english);

  final String urdu;
  final String english;
}

T? _byName<T extends Enum>(List<T> values, Object? name) {
  for (final v in values) {
    if (v.name == name) return v;
  }
  return null;
}

/// One character, colour and theme.
///
/// Used both for what the child asked for and for what a story actually
/// contains (a stored fallback story has its own fixed options).
class StoryOptions {
  const StoryOptions({
    required this.character,
    required this.color,
    required this.theme,
  });

  /// The design's preselected tiles: طوطا / پیلا / سفر.
  static const defaults = StoryOptions(
    character: StoryCharacter.parrot,
    color: StoryColor.yellow,
    theme: StoryTheme.adventure,
  );

  final StoryCharacter character;
  final StoryColor color;
  final StoryTheme theme;

  StoryOptions copyWith({
    StoryCharacter? character,
    StoryColor? color,
    StoryTheme? theme,
  }) => StoryOptions(
    character: character ?? this.character,
    color: color ?? this.color,
    theme: theme ?? this.theme,
  );

  Map<String, Object?> toJson() => {
    'character': character.name,
    'color': color.name,
    'theme': theme.name,
  };

  /// Null when any value is missing or unknown.
  static StoryOptions? fromJson(Object? json) {
    if (json is! Map) return null;
    final character = _byName(StoryCharacter.values, json['character']);
    final color = _byName(StoryColor.values, json['color']);
    final theme = _byName(StoryTheme.values, json['theme']);
    if (character == null || color == null || theme == null) return null;
    return StoryOptions(character: character, color: color, theme: theme);
  }

  @override
  bool operator ==(Object other) =>
      other is StoryOptions &&
      other.character == character &&
      other.color == color &&
      other.theme == theme;

  @override
  int get hashCode => Object.hash(character, color, theme);

  @override
  String toString() =>
      'StoryOptions(${character.name}, ${color.name}, ${theme.name})';
}
