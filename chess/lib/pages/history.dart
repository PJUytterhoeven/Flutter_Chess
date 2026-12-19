import 'package:flutter/material.dart';

import '../models/chess_game.dart';
import '../repositories/game_repository.dart';
import '../widgets/game_card.dart';
import 'game.dart';

/// Geschiedenis: afgelopen partijen met uitslag en ELO-wijziging.
class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  final gameRepository = GameRepository();
  late final Stream<List<ChessGame>> myGamesStream;

  @override
  void initState() {
    super.initState();
    myGamesStream = gameRepository.watchMyGames();
  }

  @override
  Widget build(BuildContext context) {
    final myUid = gameRepository.uid;

    return StreamBuilder<List<ChessGame>>(
      stream: myGamesStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Fout: ${snapshot.error}'));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final games = snapshot.data!.where((game) => game.isFinished).toList();
        if (games.isEmpty) {
          return const Center(child: Text('Nog geen afgelopen partijen.'));
        }

        return ListView.builder(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: games.length,
          itemBuilder: (context, index) {
            final game = games[index];
            return GameCard(
              game: game,
              myUid: myUid,
              onTap: () => Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => GamePage(gameId: game.id),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
