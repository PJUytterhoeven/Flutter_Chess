// PLAATSHOUDER
//
// Dit bestand wordt overschreven door `flutterfire configure`.
// Zie docs/STAPPENPLAN.md, stap 2. Zolang je dat niet gedaan hebt,
// start de app niet (Firebase heeft je projectgegevens nodig).

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    throw UnsupportedError(
      'Firebase is nog niet geconfigureerd. Voer "flutterfire configure" uit.',
    );
  }
}
