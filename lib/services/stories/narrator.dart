import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// How one [Narrator.speak] call ended.
enum NarrationEnd {
  /// The whole text was spoken.
  finished,

  /// [Narrator.stop] was called first.
  stopped,

  /// The voice could not speak the text.
  failed,
}

/// Reads story text aloud (FR17.4).
///
/// The interim implementation is on-device TTS ([TtsNarrator]). Backend
/// MMS-TTS audio (pending) can implement the same interface and add real
/// time positions for second-accurate seeking.
abstract class Narrator {
  /// Prepares an Urdu voice. False when none is available; the reader
  /// then advances on a reading timer instead.
  Future<bool> prepare();

  /// Speaks [text], stopping anything still being spoken first, and
  /// completes when it ends. [onProgress] receives the spoken share of
  /// the text (0–1) when the engine reports it.
  Future<NarrationEnd> speak(
    String text, {
    void Function(double fraction)? onProgress,
  });

  Future<void> stop();

  Future<void> dispose();
}

/// A narrator without a voice (tests, and builds without the TTS plugin).
class SilentNarrator implements Narrator {
  const SilentNarrator();

  @override
  Future<bool> prepare() async => false;

  @override
  Future<NarrationEnd> speak(
    String text, {
    void Function(double fraction)? onProgress,
  }) async => NarrationEnd.failed;

  @override
  Future<void> stop() async {}

  @override
  Future<void> dispose() async {}
}

/// On-device Urdu text-to-speech through `flutter_tts` (Urdu, ur-PK).
///
/// The TTS engine is shared with `AudioService` (Module 1), so only the
/// language is changed here (pitch and rate are left as they are) and the
/// engine's default voice is restored on [dispose].
class TtsNarrator implements Narrator {
  TtsNarrator({this.languages = const ['ur-PK', 'ur']});

  /// The plugin's channel (`flutter_tts`), used to route callbacks.
  static const _ttsChannel = MethodChannel('flutter_tts');

  /// Tried in order; the first one the engine has installed is used.
  final List<String> languages;

  FlutterTts? _tts;
  Completer<NarrationEnd>? _current;
  void Function(double)? _onProgress;
  int _textLength = 0;
  Map<String, String>? _defaultVoice;
  String? _language;

  @override
  Future<bool> prepare() async {
    try {
      final tts = _tts ??= FlutterTts();
      await tts.awaitSpeakCompletion(false);
      try {
        final voice = await tts.getDefaultVoice; // Android only
        if (voice is Map) {
          _defaultVoice = voice.map((k, v) => MapEntry('$k', '$v'));
        }
      } catch (_) {}
      String? language;
      for (final l in languages) {
        if (await tts.isLanguageAvailable(l) == true &&
            await _installed(tts, l)) {
          language = l;
          break;
        }
      }
      if (language == null) return false;
      _language = language;
      await _claim(tts);
      return true;
    } catch (e) {
      debugPrint('TtsNarrator: no Urdu voice ($e)');
      return false;
    }
  }

  /// The native TTS engine is shared, and `flutter_tts` sends its
  /// callbacks only to the most recently created [FlutterTts] object.
  /// Another narrator (the quiz above the reader) may have taken the
  /// callbacks or reset the voice since [prepare], so before each
  /// utterance this narrator routes the callbacks back to its own object
  /// and sets its language and handlers again.
  Future<void> _claim(FlutterTts tts) async {
    _ttsChannel.setMethodCallHandler(tts.platformCallHandler);
    final language = _language;
    if (language != null) await tts.setLanguage(language);
    tts
      ..setCompletionHandler(() => _finish(NarrationEnd.finished))
      ..setErrorHandler((_) => _finish(NarrationEnd.failed))
      // Cancellation is reported by stop() itself; the engine's late
      // cancel event could otherwise end the next utterance.
      ..setCancelHandler(() {})
      ..setProgressHandler((_, _, end, _) {
        if (_textLength > 0) _onProgress?.call(end / _textLength);
      });
  }

  /// Android can list a language whose voice data is not downloaded.
  Future<bool> _installed(FlutterTts tts, String language) async {
    if (defaultTargetPlatform != TargetPlatform.android) return true;
    try {
      return await tts.isLanguageInstalled(language) == true;
    } catch (_) {
      return true; // not reported by this engine
    }
  }

  @override
  Future<NarrationEnd> speak(
    String text, {
    void Function(double fraction)? onProgress,
  }) async {
    final tts = _tts;
    if (tts == null) return NarrationEnd.failed;
    await stop(); // never two utterances at once
    final done = Completer<NarrationEnd>();
    _current = done;
    _textLength = text.length;
    _onProgress = onProgress;
    try {
      await _claim(tts);
      final result = await tts.speak(text);
      if (result != 1) _finish(NarrationEnd.failed);
    } catch (e) {
      debugPrint('TtsNarrator.speak failed: $e');
      _finish(NarrationEnd.failed);
    }
    return done.future;
  }

  void _finish(NarrationEnd end) {
    final current = _current;
    _current = null;
    _onProgress = null;
    if (current != null && !current.isCompleted) current.complete(end);
  }

  @override
  Future<void> stop() async {
    _finish(NarrationEnd.stopped);
    try {
      await _tts?.stop();
    } catch (_) {}
  }

  @override
  Future<void> dispose() async {
    await stop();
    final tts = _tts;
    final voice = _defaultVoice;
    if (tts == null) return;
    try {
      if (voice != null && voice['name'] != null && voice['locale'] != null) {
        await tts.setVoice({
          'name': voice['name']!,
          'locale': voice['locale']!,
        });
      }
    } catch (_) {}
  }
}
