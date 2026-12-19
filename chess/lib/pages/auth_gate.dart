import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import 'home.dart';
import 'login.dart';

/// Toont de login of de app, afhankelijk van of je ingelogd bent
/// (zoals de AuthGate in workshop 2).
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  final authService = AuthService();

  /// Eén keer opgevraagd: een rebuild maakt geen nieuwe stream aan.
  late final Stream<User?> authStream;

  @override
  void initState() {
    super.initState();
    authStream = authService.authStateChanges;
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: authStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(body: Center(child: Text('Fout: ${snapshot.error}')));
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final user = snapshot.data;
        if (user == null) {
          return const LoginPage();
        }

        // Key op uid: bij wisselen van account start de HomePage opnieuw.
        return HomePage(key: ValueKey(user.uid));
      },
    );
  }
}
