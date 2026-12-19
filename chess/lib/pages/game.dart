import 'package:flutter/material.dart';

import '../config.dart';
import '../models/chess_game.dart';
import '../repositories/game_repository.dart';
import '../services/chess_rules.dart';
import '../widgets/ar_chess_view.dart';
import '../widgets/chess_board.dart';
import '../widgets/game_status_bar.dart';

/// Speelscherm: AR-view (Unity) of 2D-bord, met de Flutter-balk erboven.
///
/// Flow van een zet:
/// 1. speler tikt op een vak (in Unity of op het 2D-bord)
/// 2. Flutter selecteert het stuk en toont de mogelijke vakken
/// 3. tweede tik op een geldig vak -> GameRepository.makeMove (transactie)
/// 4. Firestore -> StreamBuilder bij beide spelers -> nieuwe stand naar Unity
class GamePage extends StatefulWidget {
  final String gameId;

  const GamePage({super.key, required this.gameId});

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> {
  final gameRepository = GameRepository();

  /// De stream wordt één keer aangemaakt (zoals in workshop 2).
  /// Zo opent een setState (bv. een vak selecteren) geen nieuwe
  /// Firestore-listener.
  late final Stream<ChessGame?> gameStream;

  String? selectedSquare;
  List<String> targets = [];
  bool showAr = useAr;
  bool boardFound = false;
  bool isSaving = false;
  bool resultShown = false;
  bool seenActive = false;

  String get myUid => gameRepository.uid;

  @override
  void initState() {
    super.initState();
    gameStream = gameRepository.watchGame(widget.gameId);
  }

  Future<void> _onSquareTapped(ChessGame game, String square) async {
    if (isSaving) return;
    if (!game.isMyTurn(myUid)) {
      _showMessage(
        game.isActive ? 'Wacht op je tegenstander.' : 'De partij is gedaan.',
      );
      return;
    }

    final myColor = game.colorOf(myUid);

    // Tweede tik: een geldig doelvak -> zet spelen
    if (selectedSquare != null && targets.contains(square)) {
      final from = selectedSquare!;
      String? promotion;
      if (ChessRules.isPromotion(game.fen, from, square)) {
        promotion = await _askPromotion();
        if (promotion == null) return;
      }
      await _makeMove(from, square, promotion);
      return;
    }

    // Eerste tik (of ander stuk): eigen stuk selecteren
    if (ChessRules.pieceColorAt(game.fen, square) == myColor) {
      setState(() {
        selectedSquare = square;
        targets = ChessRules.legalTargets(game.fen, square);
      });
    } else {
      _clearSelection();
    }
  }

  Future<void> _makeMove(String from, String to, String? promotion) async {
    setState(() => isSaving = true);
    try {
      await gameRepository.makeMove(
        widget.gameId,
        from,
        to,
        promotion: promotion,
      );
    } catch (e) {
      _showMessage(e.toString());
    } finally {
      if (mounted) {
        setState(() {
          isSaving = false;
          selectedSquare = null;
          targets = [];
        });
      }
    }
  }

  void _clearSelection() {
    setState(() {
      selectedSquare = null;
      targets = [];
    });
  }

  Future<String?> _askPromotion() {
    return showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Promotie: kies een stuk'),
        children: [
          for (final option in const [
            ('q', 'Dame ♕'),
            ('r', 'Toren ♖'),
            ('b', 'Loper ♗'),
            ('n', 'Paard ♘'),
          ])
            SimpleDialogOption(
              onPressed: () => Navigator.of(context).pop(option.$1),
              child: Text(option.$2, style: const TextStyle(fontSize: 18)),
            ),
        ],
      ),
    );
  }

  Future<void> _resign() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Opgeven?'),
        content: const Text('Je tegenstander wint dan de partij.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Annuleren'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Opgeven'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await gameRepository.resign(widget.gameId);
    }
  }

  void _showResult(ChessGame game) {
    if (resultShown) return;
    resultShown = true;
    final change = game.eloChangeFor(myUid) ?? 0;
    final title = game.isDraw
        ? 'Remise'
        : (game.winnerUid == myUid ? 'Gewonnen!' : 'Verloren');

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text('ELO: ${change >= 0 ? '+' : ''}$change'),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    });
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<ChessGame?>(
      stream: gameStream,
      builder: (context, snapshot) {
        final game = snapshot.data;
        if (game == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        // Enkel een popup als de partij gedaan is terwijl je keek
        // (niet als je een oude partij opent).
        if (game.isActive) seenActive = true;
        if (game.isFinished && seenActive) _showResult(game);

        final myColor = game.colorOf(myUid) ?? 'w';

        return Scaffold(
          appBar: AppBar(
            title: Text('Tegen ${game.opponentName(myUid)}'),
            actions: [
              if (useAr)
                IconButton(
                  tooltip: showAr ? 'Toon 2D-bord' : 'Toon AR',
                  icon: Icon(showAr ? Icons.grid_on : Icons.view_in_ar),
                  onPressed: () => setState(() => showAr = !showAr),
                ),
            ],
          ),
          body: Column(
            children: [
              GameStatusBar(game: game, myUid: myUid, onResign: _resign),
              if (isSaving) const LinearProgressIndicator(),
              Expanded(
                child: showAr
                    ? Stack(
                        children: [
                          ArChessView(
                            fen: game.fen,
                            myColor: myColor,
                            lastMove: game.lastMove,
                            selectedSquare: selectedSquare,
                            targets: targets,
                            onSquareTapped: (square) =>
                                _onSquareTapped(game, square),
                            onTrackingChanged: (found) =>
                                setState(() => boardFound = found),
                          ),
                          if (!boardFound)
                            const Positioned(
                              left: 16,
                              right: 16,
                              bottom: 24,
                              child: Card(
                                child: Padding(
                                  padding: EdgeInsets.all(12),
                                  child: Text(
                                    'Richt je camera op je geprinte schaakbord.',
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      )
                    : Center(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: ChessBoard(
                            fen: game.fen,
                            flipped: myColor == 'b',
                            selectedSquare: selectedSquare,
                            targets: targets,
                            lastMove: game.lastMove,
                            onSquareTap: (square) =>
                                _onSquareTapped(game, square),
                          ),
                        ),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
