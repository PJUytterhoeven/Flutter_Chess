import 'package:flutter/material.dart';

import '../models/player.dart';
import '../repositories/player_repository.dart';

/// Ranking: alle spelers gesorteerd op ELO.
class RankingPage extends StatefulWidget {
  const RankingPage({super.key});

  @override
  State<RankingPage> createState() => _RankingPageState();
}

class _RankingPageState extends State<RankingPage> {
  final playerRepository = PlayerRepository();
  late final Stream<List<Player>> rankingStream;

  @override
  void initState() {
    super.initState();
    rankingStream = playerRepository.watchRanking();
  }

  @override
  Widget build(BuildContext context) {
    final myUid = playerRepository.uid;
    final theme = Theme.of(context);

    return StreamBuilder<List<Player>>(
      stream: rankingStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Fout: ${snapshot.error}'));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final players = snapshot.data!;
        return ListView.separated(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: players.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final player = players[index];
            final isMe = player.id == myUid;

            return ListTile(
              tileColor: isMe ? theme.colorScheme.primaryContainer : null,
              leading: CircleAvatar(child: Text('${index + 1}')),
              title: Text(
                isMe ? '${player.displayName} (jij)' : player.displayName,
              ),
              subtitle: Text(
                '${player.wins}W · ${player.losses}V · ${player.draws}R',
              ),
              trailing: Text(
                '${player.elo}',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            );
          },
        );
      },
    );
  }
}
