import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../services/stories/narrator.dart';

/// How the reader moves through the scenes.
enum ReadingMode {
  /// Still preparing the voice.
  starting,

  /// Each scene is read aloud by the [Narrator]; the next one starts when
  /// the narration of the current one ends.
  voice,

  /// No Urdu voice is available: each scene stays for a reading time
  /// based on its length. Not narration.
  readingTimer,

  /// Sound is off (Module 1 mute): reading timer, no voice.
  muted,
}

/// Plays a story scene by scene (FR17.4, M17).
///
/// The scene count comes from the story. The previous/next controls move
/// between scenes; they do not seek by seconds. A story is completed only
/// when the last scene has been narrated or read to its end; [completions]
/// then increases by one (once per run through the story).
class StoryReaderController extends ChangeNotifier {
  StoryReaderController({
    required List<String> scenes,
    required this.narrator,
    required this.soundOn,
    Duration Function(String text)? readingTime,
  }) : assert(scenes.isNotEmpty),
       _scenes = List.unmodifiable(scenes),
       _readingTime = readingTime ?? defaultReadingTime;

  /// About 80 ms per character, between 4 and 15 seconds.
  static Duration defaultReadingTime(String text) =>
      Duration(milliseconds: (text.length * 80).clamp(4000, 15000));

  static const _tick = Duration(milliseconds: 100);

  final List<String> _scenes;
  final Narrator narrator;

  /// Module 1's mute state when the reader opened.
  final bool soundOn;
  final Duration Function(String) _readingTime;

  ReadingMode _mode = ReadingMode.starting;
  int _scene = 0;
  double _sceneFraction = 0;
  bool _playing = false;
  bool _completed = false;
  int _completions = 0;
  bool _disposed = false;

  /// Bumped whenever playback is interrupted; stale callbacks compare it.
  int _run = 0;
  Timer? _timer;
  Duration _timerElapsed = Duration.zero;

  ReadingMode get mode => _mode;
  int get sceneCount => _scenes.length;
  int get scene => _scene;
  bool get playing => _playing;
  bool get completed => _completed;
  int get completions => _completions;
  bool get canGoBack => _mode != ReadingMode.starting;
  bool get canGoForward =>
      _mode != ReadingMode.starting &&
      !_completed &&
      _scene < _scenes.length - 1;

  /// Progress through the whole story, 0–1.
  double get progress => _completed
      ? 1
      : ((_scene + _sceneFraction) / _scenes.length).clamp(0.0, 1.0);

  /// Prepares the voice and starts at the first scene.
  Future<void> start() async {
    final voice = soundOn && await narrator.prepare();
    if (_disposed) return;
    _mode = !soundOn
        ? ReadingMode.muted
        : voice
        ? ReadingMode.voice
        : ReadingMode.readingTimer;
    _playScene();
  }

  void togglePlay() {
    if (_mode == ReadingMode.starting) return;
    if (_completed) {
      restart();
    } else if (_playing) {
      pause();
    } else {
      _playScene(resume: true);
    }
  }

  void pause() {
    if (!_playing) return;
    _interrupt();
    // TTS cannot resume mid-sentence here, so a voiced scene restarts.
    if (_mode == ReadingMode.voice) _sceneFraction = 0;
    _playing = false;
    _notify();
  }

  /// Previous scene; on the first scene, restarts it. After the end, plays
  /// the last scene again.
  void previous() {
    if (!canGoBack) return;
    if (_completed) {
      _goTo(_scenes.length - 1);
    } else {
      _goTo(_scene > 0 ? _scene - 1 : 0);
    }
  }

  /// Next scene. Disabled on the last scene, so skipping never completes
  /// the story.
  void next() {
    if (!canGoForward) return;
    _goTo(_scene + 1);
  }

  /// Plays the story again from the first scene.
  void restart() {
    if (_mode == ReadingMode.starting) return;
    _goTo(0);
  }

  void _goTo(int scene) {
    _interrupt();
    _scene = scene;
    _sceneFraction = 0;
    _timerElapsed = Duration.zero;
    _completed = false;
    _playScene();
  }

  void _interrupt() {
    _run++;
    _timer?.cancel();
    _timer = null;
    if (_mode == ReadingMode.voice) unawaited(narrator.stop());
  }

  Future<void> _playScene({bool resume = false}) async {
    if (_disposed) return;
    final run = ++_run;
    if (!resume) _timerElapsed = Duration.zero;
    _playing = true;
    _notify();
    if (_mode == ReadingMode.voice) {
      final end = await narrator.speak(
        _scenes[_scene],
        onProgress: (f) {
          if (run != _run || _disposed) return;
          _sceneFraction = f.clamp(0.0, 1.0);
          _notify();
        },
      );
      if (run != _run || _disposed) return;
      switch (end) {
        case NarrationEnd.finished:
          _sceneDone();
        case NarrationEnd.failed:
          // The voice stopped working: keep going on the reading timer.
          _mode = ReadingMode.readingTimer;
          _startTimer(run);
        case NarrationEnd.stopped:
          break;
      }
    } else {
      _startTimer(run);
    }
  }

  void _startTimer(int run) {
    final total = _readingTime(_scenes[_scene]);
    _timer?.cancel();
    _timer = Timer.periodic(_tick, (t) {
      if (run != _run || _disposed) {
        t.cancel();
        return;
      }
      _timerElapsed += _tick;
      _sceneFraction = (_timerElapsed.inMilliseconds / total.inMilliseconds)
          .clamp(0.0, 1.0);
      if (_timerElapsed >= total) {
        t.cancel();
        _sceneDone();
      } else {
        _notify();
      }
    });
  }

  void _sceneDone() {
    if (_scene < _scenes.length - 1) {
      _scene++;
      _sceneFraction = 0;
      _playScene();
    } else {
      _run++;
      _playing = false;
      _completed = true;
      _sceneFraction = 1;
      _completions++;
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _run++;
    _timer?.cancel();
    unawaited(narrator.dispose());
    super.dispose();
  }
}
