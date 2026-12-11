/// Whether a library item is a story or a poem (the meta line on cards).
enum StoryKind {
  story(urdu: 'کہانی', english: 'Story'),
  poem(urdu: 'نظم', english: 'Poem');

  const StoryKind({required this.urdu, required this.english});

  final String urdu;
  final String english;

  static StoryKind fromId(String? id) =>
      id == 'poem' ? StoryKind.poem : StoryKind.story;
}

/// One item of the pre-made story library (Saved Stories, SRS FR16.1).
///
/// The library is produced and reviewed by the team in advance. An item
/// can be played only when its video file is bundled with the app
/// ([isPlayable]); otherwise the player shows "coming soon".
class StoryVideo {
  const StoryVideo({
    required this.id,
    required this.title,
    required this.kind,
    required this.duration,
    this.thumbnail,
    this.videoAsset,
    this.isPlayable = false,
  });

  /// Parses one catalog entry. [isPlayable] is decided by the library,
  /// which checks that the video file is really bundled.
  factory StoryVideo.fromJson(
    Map<String, Object?> json, {
    required bool isPlayable,
  }) {
    return StoryVideo(
      id: json['id']! as String,
      title: json['title']! as String,
      kind: StoryKind.fromId(json['kind'] as String?),
      duration: Duration(
        seconds: (json['durationSeconds'] as num?)?.toInt() ?? 0,
      ),
      thumbnail: json['thumbnail'] as String?,
      videoAsset: json['video'] as String?,
      isPlayable: isPlayable,
    );
  }

  final String id;

  /// Urdu title.
  final String title;
  final StoryKind kind;
  final Duration duration;

  /// Asset path of the card thumbnail / video poster, if any.
  final String? thumbnail;

  /// Asset path of the video, if one is listed in the catalog.
  final String? videoAsset;

  /// True only when [videoAsset] is bundled and can play offline.
  final bool isPlayable;

  /// Whole minutes for the card meta line ("3 min"), at least 1.
  int get minutes {
    final m = (duration.inSeconds / 60).round();
    return m < 1 ? 1 : m;
  }
}
