/// How the parent signed in.
enum AuthProvider { password, google }

/// The signed-in parent (`users/{uid}` in Firestore from Stage 4).
class ParentAccount {
  const ParentAccount({
    required this.uid,
    required this.name,
    required this.email,
    this.provider = AuthProvider.password,
  });

  final String uid;
  final String name;
  final String email;
  final AuthProvider provider;
}
