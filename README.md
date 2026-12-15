# Schaak op Afstand

Schaakapp waarin twee spelers op verschillende plaatsen tegen elkaar spelen, elk op een eigen geprint bord. Via AR (Unity + Vuforia) staan de stukken in 3D op het bord. Doet je tegenstander een zet, dan zie je dat stuk over jouw bord bewegen. Na elke partij wordt de ELO-rating aangepast.

Team: Pieter Jan Uytterhoeven, Mathias Broeckx

**Eerst lezen:** [docs/STAPPENPLAN.md](docs/STAPPENPLAN.md). Daar staat wat je zelf moet doen (Firebase, flutterfire, Unity).

## Stack

| Onderdeel | Technologie |
| --- | --- |
| App | Flutter 3.44 (alleen Android) |
| Login | Firebase Authentication (e-mail/wachtwoord) |
| Data | Cloud Firestore |
| Schaakregels | Dart-pakket [`chess`](https://pub.dev/packages/chess) (in Flutter) |
| AR | Unity 6.3 LTS + Vuforia 11.4.4 (Image Target), ingebed met `flutter_embed_unity` 2.0.0 |

## Mappenstructuur

Zelfde opbouw als in de cursus (workshop 2 en 3):

```text
chess/                       Flutter-project
 lib/
   main.dart                  Firebase starten, thema, AuthGate
   config.dart                useAr (AR aan/uit), startElo, eloK
   firebase_options.dart      wordt gemaakt door `flutterfire configure`
   models/
     player.dart              users/{uid}
     chess_game.dart          games/{gameId}
   services/
     auth_service.dart        Firebase Auth
     chess_rules.dart         schaakregels (pakket chess)
     elo_service.dart         ELO-berekening
   repositories/
     player_repository.dart   spelers, ranking
     game_repository.dart     partij maken/joinen, zetten (transactie), opgeven, ELO
   pages/
     auth_gate.dart           login of home
     login.dart               inloggen / registreren
     home.dart                NavigationBar + IndexedStack
     games.dart               lopende partijen, nieuwe partij, joinen met code
     lobby.dart               code delen, wachten op tegenstander
     game.dart                speelscherm (AR of 2D) + Flutter-balk
     history.dart             afgelopen partijen
     ranking.dart             spelers op ELO
     profile.dart             statistieken, naam, uitloggen
   widgets/
     ar_chess_view.dart       EmbedUnity + bridge (sessionId, RequestReady)
     chess_board.dart         2D-bord (test zonder AR)
     game_status_bar.dart     beurt, laatste zet, opgeven
     game_card.dart           partij in een lijst
 test/                       unit tests (schaakregels, ELO)
 android/                    Gradle-instellingen voor Unity, MainActivity
ChessAR/                     Unity-project (Vuforia)
  Assets/Scripts/            C#-scripts (ChessBridge, ChessBoardManager, ...)
docs/
  STAPPENPLAN.md             wat je zelf moet doen
  UNITY_SETUP.md             Unity-project opzetten en exporteren
  chess_board_target.jpg     af te drukken bord = Vuforia Image Target
firestore.rules              Firestore-beveiligingsregels
```

## Firestore

**users/{uid}**: `displayName`, `elo`, `wins`, `losses`, `draws`

**games/{gameId}**: `code`, `whiteUid`, `blackUid`, `fen`, `moves`, `lastMove`, `turn`, `status`, `winnerUid`

Extra velden (niet in het oorspronkelijke plan): `players` (om "mijn partijen" op te vragen), `whiteName`, `blackName`, `lastMoveSan`, `endReason`, `whiteEloChange`, `blackEloChange`, `createdAt`, `updatedAt`.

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

## Testen

```bash
cd chess
flutter analyze
flutter test
```

Zonder Unity-export staat `useAr = false` in `chess/lib/config.dart`. Het speelscherm toont dan een 2D-bord, zodat je alles (behalve AR) al op een emulator kan testen.
