import '../models/child_avatar.dart';
import '../models/child_profile.dart';

/// Child-profile operations failed.
class ChildRepositoryFailure implements Exception {
  const ChildRepositoryFailure(this.message);
  final String message;

  static const limitReached = ChildRepositoryFailure(
    'This family already has 5 child profiles.',
  );
  static const notFound = ChildRepositoryFailure(
    'That child profile no longer exists.',
  );

  @override
  String toString() => 'ChildRepositoryFailure($message)';
}

/// The children under one parent account. Stage 2 uses
/// [DemoChildRepository]; Stage 4 adds a Firestore implementation
/// (`users/{uid}/children/{childId}`).
abstract class ChildRepository {
  static const int maxChildren = 5;

  /// Live list of the parent's children, oldest first.
  Stream<List<ChildProfile>> watchChildren(String uid);

  /// Throws [ChildRepositoryFailure.limitReached] at [maxChildren].
  Future<ChildProfile> addChild(String uid, NewChild child);

  Future<void> updateChild(String uid, ChildProfile child);

  Future<void> updateAvatar(String uid, String childId, ChildAvatar avatar);

  Future<void> deleteChild(String uid, String childId);
}
