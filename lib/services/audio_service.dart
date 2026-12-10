import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../core/constants/alif_assets.dart';
import 'app_prefs.dart';

/// Parrot sounds, spoken greetings and haptics, with a persistent mute.
///
/// The sounds recreate the Web Audio chirps in the Stitch designs
/// (`assets/sounds/*.wav`); speech uses the device's text-to-speech engine
/// with the pitch from the Kids Home design (1.3).
///
/// Audio is best-effort: if a plugin is unavailable (tests, missing TTS
/// engine) the call is ignored and the visual animation still runs.
class AudioService extends ChangeNotifier {
  AudioService(this._prefs)
      : _soundOn = _prefs?.soundOn ?? true,
        _silent = false;

  /// An instance that never touches audio plugins. Used by widget tests.
  AudioService.silent()
      : _prefs = null,
        _soundOn = false,
        _silent = true;

  final AppPrefs? _prefs;
  bool _soundOn;
  final bool _silent;

  AudioPlayer? _player;
  FlutterTts? _tts;

  /// Whether chirps and speech are allowed (the mute switch).
  bool get soundOn => _soundOn;

  Future<void> setSoundOn(bool value) async {
    if (_soundOn == value) return;
    _soundOn = value;
    notifyListeners();
    if (!value) await stop();
    await _prefs?.setSoundOn(value);
  }

  Future<void> toggleSound() => setSoundOn(!_soundOn);

  /// Screens 2 and 3: tap-to-kiss chirp.
  Future<void> playKissChirp() => _play(AlifAssets.kissChirp);

  /// Screen 7: greeting chirp before the spoken line.
  Future<void> playGreetingChirp() => _play(AlifAssets.greetingChirp);

  /// Speaks [text] in a cheerful parrot voice (pitch 1.3 as in the design).
  Future<void> speak(String text) async {
    if (!_soundOn || _silent) return;
    try {
      final tts = _tts ??= await _createTts();
      await tts.stop();
      await tts.speak(text);
    } catch (e) {
      debugPrint('AudioService.speak ignored: $e');
    }
  }

  /// The haptic pattern from the design, `navigator.vibrate([45, 30, 65])`:
  /// a short buzz, a pause, then a longer one. Haptics are not muted with
  /// sound because they are silent.
  Future<void> kissHaptic() async {
    await HapticFeedback.mediumImpact();
    await Future<void>.delayed(const Duration(milliseconds: 75));
    await HapticFeedback.heavyImpact();
  }

  Future<void> stop() async {
    try {
      await _player?.stop();
      await _tts?.stop();
    } catch (_) {}
  }

  Future<void> _play(String asset) async {
    if (!_soundOn || _silent) return;
    try {
      final player = _player ??= AudioPlayer()
        ..setReleaseMode(ReleaseMode.stop)
        ..setPlayerMode(PlayerMode.lowLatency);
      await player.stop();
      await player.play(AssetSource(asset), volume: 0.6);
    } catch (e) {
      debugPrint('AudioService._play ignored: $e');
    }
  }

  Future<FlutterTts> _createTts() async {
    final tts = FlutterTts();
    await tts.setPitch(1.3);
    await tts.setSpeechRate(0.5); // Android's normal rate (Web rate 1.0)
    await tts.setVolume(1.0);
    return tts;
  }

  @override
  void dispose() {
    _player?.dispose();
    _tts?.stop();
    super.dispose();
  }
}

/// Makes the [AudioService] available to every screen.
class AudioScope extends InheritedNotifier<AudioService> {
  const AudioScope({
    super.key,
    required AudioService audio,
    required super.child,
  }) : super(notifier: audio);

  /// The service, rebuilding [context] when the mute state changes.
  static AudioService of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AudioScope>();
    assert(scope != null, 'No AudioScope above this widget.');
    return scope!.notifier!;
  }

  /// The service without subscribing to changes (for tap handlers).
  static AudioService read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AudioScope>();
    assert(scope != null, 'No AudioScope above this widget.');
    return scope!.notifier!;
  }
}
