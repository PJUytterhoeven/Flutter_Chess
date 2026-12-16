# Stappenplan: wat je zelf moet doen

Claude heeft de Flutter-code en de Unity-scripts geschreven. De stappen hieronder vragen jouw accounts of de Unity Editor, dus die doe je zelf. Volg ze in deze volgorde.

## 0. Benodigdheden (zoals in de cursus)

- Flutter **3.44.0** (`git checkout 3.44.0` in je Flutter SDK-map), Android Studio met Android SDK API 36
- Android Studio → SDK Manager → SDK Tools → **NDK (Side by side) 28.2.13676358**
- Node.js (voor `firebase-tools`)
- Unity Hub met **Unity 6.3 LTS** (6000.3.x) + Android Build Support (OpenJDK, Android SDK & NDK)
- Een Vuforia developer-account (https://developer.vuforia.com)

## 1. Code ophalen

```bash
cd "C:\Academiejaar2026-2027\Mobile & AR\Flutter_Challenge"
git clone https://github.com/PJUytterhoeven/Flutter_Chess.git
cd Flutter_Chess/chess
flutter pub get
```

## 2. Firebase (één keer, door één teamlid)

1. Ga naar https://console.firebase.google.com → **Add project** → naam bv. `schaak-op-afstand` (Google Analytics mag uit).
2. **Build → Authentication → Get started → Sign-in method → Email/Password → Enable**.
3. **Build → Firestore Database → Create database** → kies een locatie in Europa (bv. `eur3`) → start in **test mode**.
4. **Firestore → Rules**: plak de inhoud van [`firestore.rules`](../firestore.rules) en klik **Publish**.
5. Voeg je groepsgenoot toe: **Project settings → Users and permissions → Add member**.

## 3. Flutter koppelen aan Firebase (elk teamlid)

```bash
npm install -g firebase-tools
firebase login
dart pub global activate flutterfire_cli
cd chess
flutterfire configure
```

- Kies je Firebase-project en vink enkel **android** aan.
- Dit overschrijft `chess/lib/firebase_options.dart` (nu een plaatshouder) en maakt `chess/android/app/google-services.json`.
- Commit die twee bestanden, dan hoeft je groepsgenoot dit niet opnieuw te doen.

## 4. De app testen zonder AR

`chess/lib/config.dart` heeft `useAr = false`. Start een emulator en:

```bash
cd chess
flutter run
```

Test met twee accounts (bv. emulator + je eigen gsm):
1. Registreer speler A en kies **Nieuwe partij**. Je ziet een code.
2. Registreer speler B en kies **Partij joinen** met die code.
3. Speel een paar zetten op het 2D-bord. Tik op een stuk en daarna op een groen bolletje.
4. Kijk in Firestore naar de collecties `users` en `games`.
5. Test **Opgeven**, en kijk of de ELO aangepast wordt in **Ranking** en **Profiel**.

## 5. Unity-project (AR)

Volg [UNITY_SETUP.md](UNITY_SETUP.md). Kort samengevat:
1. Druk `docs/chess_board_target.jpg` af en upload het in de Vuforia Target Manager.
2. Open het Unity-project `ChessAR` en installeer Vuforia en flutter_embed_unity.
3. De scripts staan al in `ChessAR/Assets/Scripts`. Bouw de scène.
4. Exporteer naar `chess/android/unityLibrary`.

## 6. AR aanzetten in Flutter

1. Zet in `chess/lib/config.dart`: `const bool useAr = true;`
2. Sluit een **echte Android-gsm** aan (AR werkt niet op een emulator).
3. Voer `flutter clean` en daarna `flutter run` uit.
4. Open een partij, richt je camera op het geprinte bord en tik op een stuk.

> De Gradle-bestanden zijn al aangepast (`settings.gradle.kts`, `build.gradle.kts`, `app/build.gradle.kts`). Ze nemen `unityLibrary` automatisch mee zodra die map bestaat. `MainActivity` breidt al `FakeUnityPlayerActivity` uit, en Impeller staat uit in het manifest.

## Problemen?

| Probleem | Oplossing |
| --- | --- |
| `Firebase is nog niet geconfigureerd` | Stap 3 (`flutterfire configure`) |
| `PERMISSION_DENIED` in Firestore | Stap 2.4: regels gepubliceerd? |
| Zwart camerabeeld | Impeller moet uit staan (staat al in AndroidManifest.xml) |
| Unity-wijziging niet zichtbaar | Opnieuw exporteren, `flutter clean`, opnieuw bouwen (hot reload werkt niet voor Unity) |
| `NDK not found` | Stap 0: NDK 28.2.13676358 installeren |
