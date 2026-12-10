import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/child_avatar.dart';
import '../models/child_profile.dart';
import '../models/parent_account.dart';
import '../services/app_prefs.dart';
import '../services/auth_service.dart';
import '../services/child_repository.dart';

/// App-wide session state shared by every screen:
///
/// * the signed-in **parent** and their live list of **children**;
/// * the **selected child** (saved on the device per parent);
/// * **parent mode**: whether a grown-up has proved themselves in this
///   session (login, sign-up or the Parental Gate). It is always off at
///   launch and turns off as soon as a child opens Kids Home, so children
///   can't reach parent management.
class SessionController extends ChangeNotifier {
  SessionController({
    required this.prefs,
    required this.auth,
    required this.children,
  });

  final AppPrefs prefs;
  final AuthService auth;
  final ChildRepository children;

  ParentAccount? _parent;
  List<ChildProfile> _childList = const [];
  bool _childrenLoaded = false;
  String? _selectedChildId;
  bool _parentMode = false;
  StreamSubscription<List<ChildProfile>>? _childSub;
  StreamSubscription<ParentAccount?>? _authSub;

  ParentAccount? get parent => _parent;
  bool get isSignedIn => _parent != null;
  List<ChildProfile> get childList => _childList;
  bool get childrenLoaded => _childrenLoaded;
  bool get parentMode => _parentMode;
  bool get canAddChild => _childList.length < ChildRepository.maxChildren;

  ChildProfile? get selectedChild {
    for (final c in _childList) {
      if (c.id == _selectedChildId) return c;
    }
    return null;
  }

  ChildProfile? childById(String id) {
    for (final c in _childList) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// Called once at launch (screen 1). Applies "Remember me": if it was
  /// off, the parent is signed out so the app asks for login again.
  Future<void> start() async {
    _authSub = auth.parentChanges.listen(_onParentChanged);
    if (auth.currentParent != null && !prefs.rememberMe) {
      await auth.signOut();
    }
    _onParentChanged(auth.currentParent);
  }

  void _onParentChanged(ParentAccount? parent) {
    if (parent?.uid == _parent?.uid) return;
    _parent = parent;
    _childSub?.cancel();
    _childList = const [];
    _childrenLoaded = false;
    _parentMode = false;
    _selectedChildId = parent == null ? null : prefs.selectedChildId(parent.uid);
    if (parent != null) {
      _childSub = children.watchChildren(parent.uid).listen((list) {
        _childList = list;
        _childrenLoaded = true;
        if (_selectedChildId != null && selectedChild == null) {
          _selectedChildId = null; // the selected child was deleted
          prefs.setSelectedChildId(parent.uid, null);
        }
        notifyListeners();
      });
    }
    notifyListeners();
  }

  // ── Onboarding ──────────────────────────────────────────────────────
  bool get onboardingSeen => prefs.onboardingSeen;
  Future<void> completeOnboarding() => prefs.setOnboardingSeen();

  // ── Authentication ──────────────────────────────────────────────────
  Future<void> signIn({
    required String email,
    required String password,
    required bool rememberMe,
  }) async {
    final parent = await auth.signIn(email: email, password: password);
    await prefs.setRememberMe(rememberMe);
    _onParentChanged(parent);
    _enterParentMode();
  }

  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    final parent =
        await auth.signUp(name: name, email: email, password: password);
    await prefs.setRememberMe(true);
    _onParentChanged(parent);
    _enterParentMode();
  }

  Future<void> signInWithGoogle() async {
    final parent = await auth.signInWithGoogle();
    await prefs.setRememberMe(true);
    _onParentChanged(parent);
    _enterParentMode();
  }

  Future<void> sendPasswordReset(String email) =>
      auth.sendPasswordReset(email);

  /// Log out (parent area). The intro is not shown again afterwards.
  Future<void> signOut() async {
    final uid = _parent?.uid;
    if (uid != null) await prefs.setSelectedChildId(uid, null);
    await auth.signOut();
    _onParentChanged(null);
  }

  // ── Parent mode ─────────────────────────────────────────────────────
  /// The Parental Gate (screen 9) was solved.
  void unlockParentMode() => _enterParentMode();

  void _enterParentMode() {
    if (_parentMode) return;
    _parentMode = true;
    notifyListeners();
  }

  // ── Children ────────────────────────────────────────────────────────
  /// A child was chosen (screens 6 / 10): remember them and leave parent
  /// mode before Kids Home opens.
  Future<void> selectChild(String childId) async {
    _selectedChildId = childId;
    _parentMode = false;
    notifyListeners();
    final uid = _parent?.uid;
    if (uid != null) await prefs.setSelectedChildId(uid, childId);
  }

  Future<ChildProfile> addChild(NewChild child) =>
      children.addChild(_requireUid(), child);

  Future<void> updateChild(ChildProfile child) =>
      children.updateChild(_requireUid(), child);

  Future<void> updateAvatar(String childId, ChildAvatar avatar) =>
      children.updateAvatar(_requireUid(), childId, avatar);

  Future<void> deleteChild(String childId) =>
      children.deleteChild(_requireUid(), childId);

  String _requireUid() {
    final uid = _parent?.uid;
    if (uid == null) throw StateError('No parent is signed in.');
    return uid;
  }

  @override
  void dispose() {
    _childSub?.cancel();
    _authSub?.cancel();
    super.dispose();
  }
}
