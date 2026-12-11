import 'dart:convert';

import 'package:flutter/services.dart';

import '../../models/stories/story_video.dart';

/// The pre-made story library shown on Saved Stories (SRS FR16.1).
abstract class StoryLibrary {
  /// All library items, in catalog order.
  Future<List<StoryVideo>> loadAll();
}

/// Reads the catalog bundled at [catalogPath] and marks an item playable
/// only when its video file is actually in the app bundle.
class AssetStoryLibrary implements StoryLibrary {
  AssetStoryLibrary({
    AssetBundle? bundle,
    this.catalogPath = 'assets/stories/library.json',
  }) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;
  final String catalogPath;

  List<StoryVideo>? _cache;

  @override
  Future<List<StoryVideo>> loadAll() async {
    final cached = _cache;
    if (cached != null) return cached;

    final raw = await _bundle.loadString(catalogPath);
    final json = jsonDecode(raw) as Map<String, Object?>;
    final items = (json['items'] as List<Object?>? ?? const [])
        .cast<Map<String, Object?>>();

    final manifest = await AssetManifest.loadFromAssetBundle(_bundle);
    final bundled = manifest.listAssets().toSet();

    final result = [
      for (final item in items)
        StoryVideo.fromJson(
          item,
          isPlayable:
              item['video'] is String &&
              bundled.contains(item['video']! as String),
        ),
    ];
    return _cache = List.unmodifiable(result);
  }
}
