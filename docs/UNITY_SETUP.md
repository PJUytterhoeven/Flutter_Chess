# Unity-project opzetten (AR-schaakbord)

Dezelfde werkwijze als in de cursus: Vuforia "Get started", "Single image tracking", "Flutter integration" en Flutter Workshop 3 "Swipe in AR".

## 1. Image Target (Vuforia)

1. Druk `docs/chess_board_target.jpg` af, bv. op A4 of A3. Het formaat kies je zelf, zolang het beeld vierkant blijft (niet uitrekken). Beide spelers drukken het af op hetzelfde formaat.
2. Meet de **breedte van het volledige blad-vierkant** (met de gekleurde rand), bv. 19 cm → `0.19`.
3. https://developer.vuforia.com → **Target Manager** → **Generate Database** → naam `ChessBoard`, type **Device**.
4. **Add Target** → type **Image** → upload `chess_board_target.jpg` → **Width** = de gemeten breedte in meter (bv. `0.19`) → naam `chess_board`.
5. Wacht tot de status **Active** is. De rating moet minstens 3 sterren zijn (de gekleurde rand zorgt daarvoor).
6. **Download Database** → **Unity Editor** → je krijgt `ChessBoard.unitypackage`.
7. **Plan → License Manager** → maak een (gratis) Basic license key.

## 2. Project

Het Unity-project staat al in de repo: `ChessAR/` (Unity 6.3 LTS, Universal 3D). Open het via Unity Hub → **Add → Add project from disk** → kies de map `ChessAR`.

De scripts staan in `ChessAR/Assets/Scripts`. Unity maakt de `.meta`-bestanden aan zodra je het project opent. Commit die mee.

## 3. Packages

**Window → Package Manager**:

1. **Unity Registry → AR Foundation → Install**
2. **+ → Install package from git URL** → `https://github.com/mcloots/vuforia_package_11.4.4.git`
3. **+ → Install package by name** → `com.unity.nuget.newtonsoft-json` (voor `JObject`, zoals in workshop 3)
4. Controleer of **Input System** geïnstalleerd is (standaard in Unity 6). Bij de vraag "enable the new input system backends" kies je **Yes**.
5. Download `flutter_embed_unity_6000_0.unitypackage` van https://github.com/learntoflutter/flutter_embed_unity/releases en kies **Assets → Import Package → Custom Package**. Als het gelukt is, zie je een menu **Flutter Embed**.
6. Dubbelklik `ChessBoard.unitypackage` (de Vuforia-database) → **Import**.

## 4. Scène bouwen (SampleScene)

### ARCamera
1. Verwijder de **Main Camera**.
2. Hierarchy → rechtsklik → **Vuforia Engine → AR Camera**. Aanvaard de voorwaarden.
3. Inspector → **Open Vuforia Engine configuration** → **Add License** → plak je license key.

### ImageTarget
1. Hierarchy → **Vuforia Engine → Image Target**.
2. Inspector → **Type: From Database**, **Database: ChessBoard**, **Image Target: chess_board**.

### Board
1. Rechtsklik op de ImageTarget → **Create Empty** → naam `Board`. Zet Position, Rotation en Scale op 0 / 0 / 1.
2. Sleep **ChessBoardManager.cs** op `Board`.
3. Stel **Board Size** in: het speelveld (8×8, zonder rand) is **2/3 van de breedte van het blad**. Bij een target van 0.19 m is dat `0.19 × 2 / 3 = 0.1267`.
4. **Board Center**: laat op (0, 0, 0). Het speelveld staat in het midden van de afbeelding.
5. **Piece Prefabs**: laat voorlopig leeg. Er verschijnen dan eenvoudige vormen (cilinder = pion, kubus = toren, ...). Later kan je 3D-modellen van Sketchfab gebruiken (zoals in workshop 1): zet ze in een prefab met de onderkant op y = 0 en sleep ze in de 12 velden. Met **Piece Scale** pas je de grootte aan.

### FlutterBridge
1. Hierarchy → **Create Empty** → naam **exact** `FlutterBridge`. Flutter stuurt berichten naar deze naam.
2. Sleep **ChessBridge.cs** erop.
3. **Board** → sleep het `Board`-object. **Ar Camera** → sleep de `ARCamera`.

### Tracking koppelen
1. Selecteer de **ImageTarget** → component **Default Observer Event Handler**.
2. **On Target Found ()** → **+** → sleep `FlutterBridge` → kies **ChessBridge → TargetFound**.
3. **On Target Lost ()** → **+** → sleep `FlutterBridge` → kies **ChessBridge → TargetLost**.

### Testen in de Editor
Druk op **Play** met een webcam en houd het geprinte bord voor de camera. In de Editor komen er geen berichten van Flutter, dus er staan nog geen stukken. Je kan wel testen of een klik op een vak `To Flutter: {"type":"squareTapped"...}` in de Console toont. Dat werkt pas na een `RequestReady`, dus dit is vooral een controle dat de scène goed staat.

## 5. Build settings (zoals in de cursus)

1. **File → Build Profiles** → **Android** → **Switch Platform**. Zet `SampleScene` in de scènelijst.
2. **Player Settings**:
   - Other Settings → **Scripting Backend: IL2CPP**
   - **Target Architectures: alleen ARM64**
   - **Minimum API Level: Android 10.0 (API level 29)**
   - **Target API Level: Automatic (highest installed)**
   - **Application Entry Point: Activity** (niet GameActivity)
   - **Graphics APIs**: vink *Auto Graphics API* uit, verwijder **Vulkan**, laat enkel **OpenGLES3** staan
   - Default Orientation: **Portrait**
3. Vink in het Build Profile **Export Project** aan.
4. Open `Assets/FlutterEmbed/Editor/ProjectExportChecker.cs` en verwijder de voorwaarde `!architectures.HasFlag(AndroidArchitecture.ARMv7) ||`.

## 6. Exporteren naar Flutter

1. Menu **Flutter Embed → Export project to Flutter app**.
2. Kies de map `Flutter_Chess/chess/android/unityLibrary`.
3. Open `chess/android/unityLibrary/proguard-unity.txt` en zet `# ` voor `-ignorewarnings`.
4. Ga verder met [STAPPENPLAN.md](STAPPENPLAN.md), stap 6 (`useAr = true`).

> `chess/android/unityLibrary` staat in `.gitignore`: het is gegenereerd en groot. Elk teamlid exporteert zelf vanuit hetzelfde Unity-project.
> Pas je iets aan in Unity? Exporteer opnieuw, doe `flutter clean` en bouw opnieuw.

## Scripts

| Script | Op GameObject | Wat |
| --- | --- | --- |
| `ChessBridge.cs` | FlutterBridge | Berichten van/naar Flutter, tracking, tik → raycast → vak |
| `ChessBoardManager.cs` | Board (child van ImageTarget) | 8×8-raster, stukken volgens FEN, zet-animatie, highlights |
| `BoardSquare.cs` | (automatisch) | Eén vak, kan oplichten |
| `ChessPiece.cs` | (automatisch) | Type en vak van een stuk |

## Coördinaten

- Lokaal t.o.v. de ImageTarget, in meter. **X** = lijnen a → h, **Z** = rijen 1 → 8.
- a1 ligt **linksonder** als je de afbeelding rechtop houdt (titel "SCHAAK OP AFSTAND" bovenaan).
- Wit zit aan de onderkant van het blad en zwart aan de bovenkant. De speler met zwart legt het blad dus gewoon andersom op tafel.
