import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';
import 'pages/auth_gate.dart';

const Color chessBrown = Color(0xFF8B5A2B);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Schaak op Afstand',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: chessBrown),
        scaffoldBackgroundColor: const Color(0xFFF8F4EF),
        textTheme: ThemeData.light().textTheme.apply(
          bodyColor: const Color(0xFF2B211A),
          displayColor: const Color(0xFF2B211A),
        ),
      ),
      home: const AuthGate(),
    );
  }
}
