import '../models/parent_account.dart';

/// Why a sign-in / sign-up attempt failed, with a parent-friendly message.
class AuthFailure implements Exception {
  const AuthFailure(this.code, this.message);

  /// Stable code (mirrors Firebase Auth codes from Stage 4).
  final String code;

  /// Message shown in the form's feedback line.
  final String message;

  static const invalidCredential = AuthFailure(
    'invalid-credential',
    "Hmm, that email or password doesn't match.",
  );
  static const emailInUse = AuthFailure(
    'email-already-in-use',
    'An account already uses this email. Try logging in instead.',
  );
  static const weakPassword = AuthFailure(
    'weak-password',
    'Please use at least 6 characters for the password.',
  );
  static const invalidEmail = AuthFailure(
    'invalid-email',
    'Please enter a valid parent email.',
  );
  static const cancelled = AuthFailure('cancelled', '');
  static const network = AuthFailure(
    'network-request-failed',
    'No internet connection. Please try again.',
  );

  @override
  String toString() => 'AuthFailure($code)';
}

/// Parent authentication. Stage 2 uses [DemoAuthService]; Stage 4 adds a
/// Firebase Authentication implementation of this same interface.
abstract class AuthService {
  /// The signed-in parent, or null.
  ParentAccount? get currentParent;

  /// Emits whenever the signed-in parent changes.
  Stream<ParentAccount?> get parentChanges;

  Future<ParentAccount> signIn({
    required String email,
    required String password,
  });

  Future<ParentAccount> signUp({
    required String name,
    required String email,
    required String password,
  });

  /// Throws [AuthFailure.cancelled] if the parent closes the account picker.
  Future<ParentAccount> signInWithGoogle();

  /// Always completes normally for unknown emails, so the app never reveals
  /// which emails have accounts.
  Future<void> sendPasswordReset(String email);

  Future<void> signOut();
}
