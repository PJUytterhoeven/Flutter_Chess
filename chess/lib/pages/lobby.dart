import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/chess_game.dart';
import '../repositories/game_repository.dart';
import 'game.dart';

/// Lobby: toont de partijcode en wacht tot de tegenstander joint.
class LobbyPage extends StatefulWidget {
  final String gameId;

  const LobbyPage({super.key, required this.gameId});

  @override
  State<LobbyPage> createState() => _LobbyPageState();
}

class _LobbyPageState extends State<LobbyPage> {
  final gameRepository = GameRepository();
  late final Stream<ChessGame?> gameStream;
  bool hasNavigated = false;

  @override
  void initState() {
    super.initState();
    gameStream = gameRepository.watchGame(widget.gameId);
  }

  void _goToGame() {
    if (hasNavigated) return;
    hasNavigated = true;
    // Na de build, want we zitten nog in de StreamBuilder.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => GamePage(gameId: widget.gameId),
        ),
      );
    });
  }

  Future<void> _cancel() async {
    await gameRepository.cancelGame(widget.gameId);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Lobby')),
      body: StreamBuilder<ChessGame?>(
        stream: gameStream,
        builder: (context, snapshot) {
          final game = snapshot.data;
          if (game == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (game.isActive) {
            _goToGame();
          }

          return Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Deel deze code met je tegenstander',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 16),
                Card(
                  color: theme.colorScheme.primaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: SelectableText(
                      game.code,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.displayMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        letterSpacing: 8,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: game.code));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Code gekopieerd')),
                    );
                  },
                  icon: const Icon(Icons.copy),
                  label: const Text('Kopieer code'),
                ),
                const SizedBox(height: 32),
                const Center(child: CircularProgressIndicator()),
                const SizedBox(height: 16),
                Text(
                  'Wachten op tegenstander...\nJij speelt met wit.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge,
                ),
                const SizedBox(height: 32),
                if (game.isWaiting)
                  OutlinedButton(
                    onPressed: _cancel,
                    child: const Text('Partij annuleren'),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
