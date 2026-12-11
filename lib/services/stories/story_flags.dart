import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Kinds of per-child marks a child can toggle in Module 6.
enum StoryFlag {
  /// Player "پسند" chip.
  liked,

  /// Player "محفوظ" chip.
  saved,

  /// A bookmark on a library item. (A created story's bookmark is kept
  /// on the story itself, in `StoryHistory`.)
  bookmarked,
}

/// Per-child story marks (like / save / bookmark), kept on this device.
///
/// With [persist] the marks survive restarts (SharedPreferences, key
/// `storyFlags_{childId}`); without it they live in memory only (tests).
/// They are not synced to the cloud.
class StoryFlags extends ChangeNotifier {
  StoryFlags({SharedPreferences? persist}) : _prefs = persist;

  final SharedPreferences? _prefs;
  final Map<String, Map<StoryFlag, Set<String>>> _byChild = {};

  static String _key(String childId) => 'storyFlags_$childId';

  Map<StoryFlag, Set<String>> _flagsOf(String childId) {
    return _byChild.putIfAbsent(childId, () {
      final flags = {for (final f in StoryFlag.values) f: <String>{}};
      final raw = _prefs?.getString(_key(childId));
      if (raw != null) {
        try {
          final json = jsonDecode(raw) as Map<String, Object?>;
          for (final f in StoryFlag.values) {
            final ids = json[f.name];
            if (ids is List) flags[f]!.addAll(ids.whereType<String>());
          }
        } on FormatException {
          // A corrupt entry starts empty rather than crashing the module.
        }
      }
      return flags;
    });
  }

  bool isSet(String childId, StoryFlag flag, String itemId) =>
      _flagsOf(childId)[flag]!.contains(itemId);

  /// Flips the mark and returns its new value.
  Future<bool> toggle(String childId, StoryFlag flag, String itemId) async {
    final set = _flagsOf(childId)[flag]!;
    final now = !set.remove(itemId);
    if (now) set.add(itemId);
    notifyListeners();
    await _save(childId);
    return now;
  }

  Future<void> _save(String childId) async {
    final prefs = _prefs;
    if (prefs == null) return;
    final flags = _flagsOf(childId);
    await prefs.setString(
      _key(childId),
      jsonEncode({
        for (final f in StoryFlag.values) f.name: flags[f]!.toList(),
      }),
    );
  }
}
