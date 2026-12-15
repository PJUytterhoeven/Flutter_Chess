// Algemene instellingen van de app.

/// Zet op `true` zodra je het Unity-project geëxporteerd hebt naar
/// `android/unityLibrary` (zie docs/UNITY_SETUP.md).
///
/// Zolang dit `false` is, toont het speelscherm een 2D-bord in Flutter.
/// Zo kunnen jullie de app (login, lobby, zetten, ELO) al testen op een
/// emulator, zonder AR.
const bool useAr = false;

/// Naam van het GameObject in de Unity-scène waarop ChessBridge.cs staat.
const String unityBridge = 'FlutterBridge';

/// Startwaarde van de ELO-rating voor nieuwe spelers.
const int startElo = 1200;

/// K-factor voor de ELO-berekening (hoe sterk een rating verandert).
const int eloK = 32;
