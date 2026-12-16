import 'package:firebase_auth/firebase_auth.dart';

/// Kleine wrapper rond Firebase Authentication (zoals in workshop 2).
class AuthService {
  final FirebaseAuth auth = FirebaseAuth.instance;

  Stream<User?> get authStateChanges => auth.authStateChanges();

  User? get currentUser => auth.currentUser;

  Future<void> signIn({required String email, required String password}) {
    return auth.signInWithEmailAndPassword(email: email, password: password);
  }

  /// Maakt een account aan en logt meteen in.
  Future<User> register({
    required String email,
    required String password,
  }) async {
    final credential = await auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    return credential.user!;
  }

  Future<void> signOut() => auth.signOut();
}
