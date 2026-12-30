# Schaak op Afstand

Schaakapp voor Android waarin twee spelers op verschillende plaatsen tegen elkaar spelen, elk op een eigen geprint bord. Via AR (Unity + Vuforia) staan de stukken in 3D op het bord. Doet je tegenstander een zet, dan zie je dat stuk over jouw bord bewegen.

Team: Pieter Jan Uytterhoeven, Mathias Broeckx

## Functies

- Registreren en inloggen met e-mail en wachtwoord
- Partij starten en je tegenstander uitnodigen met een code van 6 tekens
- Spelen in AR op een geprint bord, of op een 2D-bord in de app
- Controle van alle zetten, met schaakmat, remise, promotie en opgeven
- ELO-rating, ranking, statistieken en geschiedenis van je partijen

## Stack

| Onderdeel | Technologie |
| --- | --- |
| App | Flutter 3.44 (Android) |
| Login | Firebase Authentication (e-mail/wachtwoord) |
| Data | Cloud Firestore |
| Schaakregels | Dart-pakket [`chess`](https://pub.dev/packages/chess) |
| AR | Unity 6.3 LTS + Vuforia 11.4.4 (Image Target), ingebed met `flutter_embed_unity` 2.0.0 |

## Vereisten

- Flutter 3.44 of hoger
- Android Studio met Android SDK 36 en NDK 28.2.13676358
- Voor AR: Unity 6000.3.24f1 met Android Build Support, en een Android-toestel (ARM64, Android 10 of hoger)

De Firebase-configuratie en de Vuforia-database zitten in de repository.

## Installeren

```bash
git clone https://github.com/PJUytterhoeven/Flutter_Chess.git
cd Flutter_Chess/chess
flutter pub get
```

Gebruik op Windows een pad zonder `&`, anders mislukt de Gradle-build.

## App starten met AR

1. Open de map `ChessAR` in Unity en open de scène `Assets/Scenes/SampleScene`.
2. Kies **Chess AR → 2. Apply Android Settings**. Dit schakelt over naar Android en zet de exportinstellingen goed.
3. Kies **Flutter Embed → Export project to flutter app (Android)** en selecteer de map `chess/android/unityLibrary`.
4. Zet in `chess/android/unityLibrary/proguard-unity.txt` een `#` voor `-ignorewarnings`.
5. Sluit een Android-toestel aan en start de app:

```bash
cd chess
flutter run
```

Na een wijziging in Unity exporteer je opnieuw en voer je `flutter clean` uit voor je de app start.

## App starten zonder AR

Zonder Unity-export draait de app met een 2D-bord, ook op een emulator. Zet in `chess/lib/config.dart`:

```dart
const bool useAr = false;
```

Start daarna de app met `flutter run` vanuit de map `chess`.

## Spelen

1. Print [`docs/chess_board_target.jpg`](docs/chess_board_target.jpg) vierkant af, bij voorkeur op A3 (ongeveer 30 × 30 cm).
2. Speler 1 kiest **Nieuwe partij** en deelt de code. Speler 1 speelt met wit.
3. Speler 2 kiest **Partij joinen** en geeft de code in.
4. Richt de camera op het bord, tik op een stuk en daarna op een opgelicht vak. Wit zit aan de kant van rij 1, zwart aan de kant van rij 8.

Met het icoon rechtsboven wissel je tussen AR en het 2D-bord.

## Testen

```bash
cd chess
flutter analyze
flutter test
```

## Eigen Firebase-project gebruiken

1. Maak een Firebase-project met **Authentication** (Email/Password) en **Cloud Firestore**.
2. Publiceer de regels uit [`firestore.rules`](firestore.rules) in de Firebase-console.
3. Voer `flutterfire configure` uit in de map `chess` en kies enkel Android.

## Mappenstructuur

```text
chess/                Flutter-app
  lib/
    config.dart       instellingen (AR aan/uit, ELO)
    models/           speler en partij
    services/         login, schaakregels, ELO-berekening
    repositories/     lezen en schrijven in Firestore
    pages/            schermen
    widgets/          AR-view, 2D-bord, statusbalk, partijkaart
  test/               unit tests (schaakregels, ELO)
  android/            Android-project, met plaats voor de Unity-export
ChessAR/              Unity-project (Vuforia)
  Assets/Scripts/     bord, stukken en communicatie met Flutter
docs/                 af te drukken bord en Unity-documentatie
firestore.rules       beveiligingsregels van Firestore
```

## Datamodel (Firestore)

**users/{uid}**: `displayName`, `elo`, `wins`, `losses`, `draws`

**games/{gameId}**: `code`, `whiteUid`, `blackUid`, `fen`, `moves`, `lastMove`, `turn`, `status`, `winnerUid`, `players`, `whiteName`, `blackName`, `lastMoveSan`, `endReason`, `whiteEloChange`, `blackEloChange`, `createdAt`, `updatedAt`.

- `status`: `waiting` → `active` → `finished` (of `cancelled`)
- `moves`: zetten in SAN, bv. `["e4", "e5", "Nf3"]`
- `lastMove`: van-naar, bv. `e2e4` of `e7e8q`. Unity gebruikt dit voor de animatie.
- `turn`: `w` of `b`

## Flow van een zet

```text
Unity: tik op vak  ──squareTapped "e2"──▶  Flutter: stuk selecteren, mogelijke vakken berekenen
Flutter ──ShowMoves──▶ Unity: vakken oplichten
Unity: tik op "e4" ──squareTapped "e4"──▶ Flutter: zet controleren (chess) en schrijven (transactie)
Firestore ──snapshots──▶ beide toestellen ──LoadGame (animate)──▶ Unity: stuk beweegt
```

## Berichten Flutter ↔ Unity

GameObject in Unity: **FlutterBridge** met het script `ChessBridge.cs`.

| Richting | Methode / type | Data |
| --- | --- | --- |
| Flutter → Unity | `RequestReady` | sessionId (elke seconde tot Unity antwoordt) |
| Flutter → Unity | `LoadGame` | `{sessionId, fen, myColor, lastMove, animate}` |
| Flutter → Unity | `ShowMoves` | `{sessionId, from, targets: [...]}` |
| Flutter → Unity | `ClearSession` | sessionId |
| Unity → Flutter | `ready` | |
| Unity → Flutter | `tracking` | `{found}` |
| Unity → Flutter | `squareTapped` | `{square}` |
| Unity → Flutter | `error` | `{message}` |
