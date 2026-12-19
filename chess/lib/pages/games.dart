import 'package:flutter/material.dart';

import '../models/chess_game.dart';
import '../repositories/game_repository.dart';
import '../repositories/player_repository.dart';
import '../widgets/game_card.dart';
import 'game.dart';
import 'lobby.dart';

/// Home-tab: lopende partijen + nieuwe partij starten of joinen.
class GamesPage extends StatefulWidget {
  const GamesPage({super.key});

  @override
  State<GamesPage> createState() => _GamesPageState();
}

class _GamesPageState extends State<GamesPage> {
  final gameRepository = GameRepository();
  final playerRepository = PlayerRepository();
  late final Stream<List<ChessGame>> myGamesStream;
  bool isBusy = false;

  @override
  void initState() {
    super.initState();
    myGamesStream = gameRepository.watchMyGames();
  }

  Future<void> _newGame() async {
    setState(() => isBusy = true);
    try {
      final me = await playerRepository.fetchPlayer(playerRepository.uid);
      if (me == null) return;
      final gameId = await gameRepository.createGame(me);
      if (!mounted) return;
      _openLobby(gameId);
    } catch (e) {
      _showError(e);
    } finally {
      if (mounted) setState(() => isBusy = false);
    }
  }

  Future<void> _joinGame() async {
    final code = await showDialog<String>(
      context: context,
      builder: (context) => const _JoinDialog(),
    );
    if (code == null || code.isEmpty) return;

    setState(() => isBusy = true);
    try {
      final me = await playerRepository.fetchPlayer(playerRepository.uid);
      if (me == null) return;
      final gameId = await gameRepository.joinGame(code, me);
      if (!mounted) return;
      _openGame(gameId);
    } catch (e) {
      _showError(e);
    } finally {
      if (mounted) setState(() => isBusy = false);
    }
  }

  void _openLobby(String gameId) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => LobbyPage(gameId: gameId)),
    );
  }

  void _openGame(String gameId) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => GamePage(gameId: gameId)),
    );
  }

  void _showError(Object e) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(e.toString())));
  }

  @override
  Widget build(BuildContext context) {
    final myUid = gameRepository.uid;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: isBusy ? null : _newGame,
                  icon: const Icon(Icons.add),
                  label: const Text('Nieuwe partij'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: isBusy ? null : _joinGame,
                  icon: const Icon(Icons.login),
                  label: const Text('Partij joinen'),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder<List<ChessGame>>(
            stream: myGamesStream,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(child: Text('Fout: ${snapshot.error}'));
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final games = snapshot.data!
                  .where((game) => game.isWaiting || game.isActive)
                  .toList();

              if (games.isEmpty) {
                return const Center(
                  child: Text('Nog geen lopende partijen.\nStart er één!'),
                );
              }

              return ListView.builder(
                itemCount: games.length,
                itemBuilder: (context, index) {
                  final game = games[index];
                  return GameCard(
                    game: game,
                    myUid: myUid,
                    onTap: () => game.isWaiting
                        ? _openLobby(game.id)
                        : _openGame(game.id),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Dialoog om een partijcode in te geven.
class _JoinDialog extends StatefulWidget {
  const _JoinDialog();

  @override
  State<_JoinDialog> createState() => _JoinDialogState();
}

class _JoinDialogState extends State<_JoinDialog> {
  final codeController = TextEditingController();

  @override
  void dispose() {
    codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Partij joinen'),
      content: TextField(
        controller: codeController,
        autofocus: true,
        textCapitalization: TextCapitalization.characters,
        maxLength: 6,
        decoration: const InputDecoration(
          labelText: 'Partijcode',
          border: OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Annuleren'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(
            context,
          ).pop(codeController.text.trim().toUpperCase()),
          child: const Text('Joinen'),
        ),
      ],
    );
  }
}
