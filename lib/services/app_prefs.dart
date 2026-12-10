import 'package:shared_preferences/shared_preferences.dart';

/// Small settings stored on the device (not in Firestore).
///
/// | Key                   | Meaning                                         |
/// |-----------------------|-------------------------------------------------|
/// | `onboardingSeen`      | The first-launch intro (screen 2) was completed |
/// | `rememberMe`          | Keep the parent signed in between launches      |
/// | `soundOn`             | Parrot chirps and spoken greeting are allowed   |
/// | `selectedChild_{uid}` | Child last selected by this parent              |
class AppPrefs {
  AppPrefs._(this._prefs);

  final SharedPreferences _prefs;

  static const _onboardingSeen = 'onboardingSeen';
  static const _rememberMe = 'rememberMe';
  static const _soundOn = 'soundOn';
  static String _selectedChildKey(String uid) => 'selectedChild_$uid';

  static Future<AppPrefs> load() async =>
      AppPrefs._(await SharedPreferences.getInstance());

  bool get onboardingSeen => _prefs.getBool(_onboardingSeen) ?? false;
  Future<void> setOnboardingSeen() => _prefs.setBool(_onboardingSeen, true);

  /// Defaults to on, matching the switch's default state on screen 4.
  bool get rememberMe => _prefs.getBool(_rememberMe) ?? true;
  Future<void> setRememberMe(bool value) => _prefs.setBool(_rememberMe, value);

  bool get soundOn => _prefs.getBool(_soundOn) ?? true;
  Future<void> setSoundOn(bool value) => _prefs.setBool(_soundOn, value);

  String? selectedChildId(String uid) =>
      _prefs.getString(_selectedChildKey(uid));

  Future<void> setSelectedChildId(String uid, String? childId) {
    final key = _selectedChildKey(uid);
    return childId == null
        ? _prefs.remove(key)
        : _prefs.setString(key, childId);
  }
}
