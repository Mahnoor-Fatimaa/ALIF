import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../models/child_avatar.dart';
import '../../models/child_profile.dart';
import '../../models/grade.dart';
import '../../models/parent_account.dart';
import '../auth_service.dart';
import '../child_repository.dart';

/// STAGE 2 ONLY: an in-memory stand-in for Firebase Auth + Firestore.
///
/// It lets every screen and navigation flow run before Firebase is
/// connected. It is replaced by the Firebase implementations in Stage 4.
///
/// So that the returning-user flow (1 → 3 → 6) can be reviewed on the
/// emulator, the demo data can optionally be saved on the device
/// ([persist]); nothing leaves the device.
///
/// A demo parent is always available:
/// **parent@family.com / alif123** (Ayesha Khan, 3 children).
class DemoBackend {
  DemoBackend({
    this.latency = const Duration(milliseconds: 350),
    SharedPreferences? persist,
    bool seed = true,
  }) : _prefs = persist {
    if (!_restore() && seed) _seed();
  }

  /// Simulated network delay, so loading states are visible.
  final Duration latency;
  final SharedPreferences? _prefs;

  static const demoEmail = 'parent@family.com';
  static const demoPassword = 'alif123';
  static const _storageKey = 'stage2DemoBackend';

  final Map<String, _Account> _accounts = {}; // by email
  final Map<String, List<ChildProfile>> _children = {}; // by uid
  String? _sessionUid;
  int _nextId = 1;

  final _parentController = StreamController<ParentAccount?>.broadcast();
  final _childrenController = StreamController<String>.broadcast();

  late final AuthService auth = DemoAuthService._(this);
  late final ChildRepository children = DemoChildRepository._(this);

  ParentAccount? get _sessionParent {
    for (final a in _accounts.values) {
      if (a.parent.uid == _sessionUid) return a.parent;
    }
    return null;
  }

  Future<void> _delay() =>
      latency == Duration.zero ? Future.value() : Future.delayed(latency);

  String _newId(String prefix) => '$prefix${_nextId++}';

  void _seed() {
    const uid = 'demo-parent';
    _accounts[demoEmail] = const _Account(
      ParentAccount(uid: uid, name: 'Ayesha Khan', email: demoEmail),
      demoPassword,
    );
    final now = DateTime.now();
    _children[uid] = [
      ChildProfile(
        id: 'demo-sarah',
        name: 'Sarah',
        age: 6,
        grade: Grade.grade1,
        avatar: const PresetAvatar(AvatarPreset.parrot),
        stars: 20,
        streakDays: 5,
        createdAt: now.subtract(const Duration(days: 30)),
      ),
      ChildProfile(
        id: 'demo-zara',
        name: 'Zara',
        age: 5,
        grade: Grade.nurseryKg,
        avatar: const PresetAvatar(AvatarPreset.bunny),
        stars: 12,
        streakDays: 2,
        createdAt: now.subtract(const Duration(days: 20)),
      ),
      ChildProfile(
        id: 'demo-ayaan',
        name: 'Ayaan',
        age: 4,
        grade: Grade.playgroup,
        avatar: const PresetAvatar(AvatarPreset.panda),
        stars: 6,
        streakDays: 1,
        createdAt: now.subtract(const Duration(days: 10)),
      ),
    ];
  }

  // ── Optional on-device persistence (demo only) ───────────────────────
  bool _restore() {
    final raw = _prefs?.getString(_storageKey);
    if (raw == null) return false;
    try {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      for (final a in data['accounts'] as List) {
        final m = (a as Map).cast<String, dynamic>();
        _accounts[m['email'] as String] = _Account(
          ParentAccount(
            uid: m['uid'] as String,
            name: m['name'] as String,
            email: m['email'] as String,
            provider: m['provider'] == 'google'
                ? AuthProvider.google
                : AuthProvider.password,
          ),
          m['password'] as String?,
        );
      }
      (data['children'] as Map).forEach((uid, list) {
        _children[uid as String] = [
          for (final c in list as List)
            ChildProfile.fromMap(
              (c as Map)['id'] as String,
              c.cast<String, Object?>(),
            ),
        ];
      });
      _sessionUid = data['session'] as String?;
      _nextId = (data['nextId'] as num?)?.toInt() ?? 1;
      return true;
    } catch (_) {
      return false; // corrupt demo data: start fresh
    }
  }

  void _save() {
    final prefs = _prefs;
    if (prefs == null) return;
    prefs.setString(
      _storageKey,
      jsonEncode({
        'accounts': [
          for (final a in _accounts.values)
            {
              'uid': a.parent.uid,
              'name': a.parent.name,
              'email': a.parent.email,
              'provider': a.parent.provider.name,
              'password': a.password,
            },
        ],
        'children': {
          for (final e in _children.entries)
            e.key: [
              for (final c in e.value) {'id': c.id, ...c.toMap()},
            ],
        },
        'session': _sessionUid,
        'nextId': _nextId,
      }),
    );
  }

  void _setSession(ParentAccount? parent) {
    _sessionUid = parent?.uid;
    _save();
    _parentController.add(parent);
  }

  void _childrenChanged(String uid) {
    _save();
    _childrenController.add(uid);
  }
}

class _Account {
  const _Account(this.parent, this.password);
  final ParentAccount parent;
  final String? password; // null for Google accounts
}

class DemoAuthService implements AuthService {
  DemoAuthService._(this._b);
  final DemoBackend _b;

  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  ParentAccount? get currentParent => _b._sessionParent;

  @override
  Stream<ParentAccount?> get parentChanges => _b._parentController.stream;

  @override
  Future<ParentAccount> signIn({
    required String email,
    required String password,
  }) async {
    await _b._delay();
    final account = _b._accounts[email.trim().toLowerCase()];
    if (account == null || account.password != password) {
      throw AuthFailure.invalidCredential;
    }
    _b._setSession(account.parent);
    return account.parent;
  }

  @override
  Future<ParentAccount> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    await _b._delay();
    final key = email.trim().toLowerCase();
    if (!_emailPattern.hasMatch(key)) throw AuthFailure.invalidEmail;
    if (password.length < 6) throw AuthFailure.weakPassword;
    if (_b._accounts.containsKey(key)) throw AuthFailure.emailInUse;
    final parent = ParentAccount(
      uid: _b._newId('parent-'),
      name: name.trim(),
      email: key,
    );
    _b._accounts[key] = _Account(parent, password);
    _b._children[parent.uid] = [];
    _b._setSession(parent);
    return parent;
  }

  @override
  Future<ParentAccount> signInWithGoogle() async {
    await _b._delay();
    // Demo: a fixed Google account stands in for the account picker.
    const key = 'google.parent@gmail.com';
    var account = _b._accounts[key];
    if (account == null) {
      account = _Account(
        ParentAccount(
          uid: _b._newId('google-'),
          name: 'Google Parent',
          email: key,
          provider: AuthProvider.google,
        ),
        null,
      );
      _b._accounts[key] = account;
      _b._children[account.parent.uid] = [];
    }
    _b._setSession(account.parent);
    return account.parent;
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    await _b._delay();
    if (!_emailPattern.hasMatch(email.trim())) throw AuthFailure.invalidEmail;
  }

  @override
  Future<void> signOut() async {
    _b._setSession(null);
  }
}

class DemoChildRepository implements ChildRepository {
  DemoChildRepository._(this._b);
  final DemoBackend _b;

  List<ChildProfile> _list(String uid) => _b._children.putIfAbsent(uid, () => []);

  @override
  Stream<List<ChildProfile>> watchChildren(String uid) async* {
    yield List.unmodifiable(_list(uid));
    await for (final changed in _b._childrenController.stream) {
      if (changed == uid) yield List.unmodifiable(_list(uid));
    }
  }

  @override
  Future<ChildProfile> addChild(String uid, NewChild child) async {
    await _b._delay();
    final list = _list(uid);
    if (list.length >= ChildRepository.maxChildren) {
      throw ChildRepositoryFailure.limitReached;
    }
    final profile = ChildProfile(
      id: _b._newId('child-'),
      name: child.name.trim(),
      age: child.age,
      grade: child.grade,
      createdAt: DateTime.now(),
    );
    list.add(profile);
    _b._childrenChanged(uid);
    return profile;
  }

  @override
  Future<void> updateChild(String uid, ChildProfile child) async {
    await _b._delay();
    final list = _list(uid);
    final i = list.indexWhere((c) => c.id == child.id);
    if (i < 0) throw ChildRepositoryFailure.notFound;
    list[i] = child;
    _b._childrenChanged(uid);
  }

  @override
  Future<void> updateAvatar(
    String uid,
    String childId,
    ChildAvatar avatar,
  ) async {
    await _b._delay();
    final list = _list(uid);
    final i = list.indexWhere((c) => c.id == childId);
    if (i < 0) throw ChildRepositoryFailure.notFound;
    list[i] = list[i].copyWith(avatar: avatar);
    _b._childrenChanged(uid);
  }

  @override
  Future<void> deleteChild(String uid, String childId) async {
    await _b._delay();
    final list = _list(uid);
    final before = list.length;
    list.removeWhere((c) => c.id == childId);
    if (list.length == before) throw ChildRepositoryFailure.notFound;
    _b._childrenChanged(uid);
  }
}
