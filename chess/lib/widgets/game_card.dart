import 'package:flutter/material.dart';

import '../models/chess_game.dart';

/// Kaartje voor één partij in een lijst (lopend of afgelopen).
class GameCard extends StatelessWidget {
  final ChessGame game;
  final String myUid;
  final VoidCallback? onTap;

  const GameCard({
    super.key,
    required this.game,
    required this.myUid,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final myColor = game.colorOf(myUid);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: myColor == 'w' ? Colors.white : Colors.black87,
          child: Icon(
            Icons.extension,
            color: myColor == 'w' ? Colors.black87 : Colors.white,
          ),
        ),
        title: Text('Tegen ${game.opponentName(myUid)}'),
        subtitle: Text(_subtitle()),
        trailing: _trailing(theme),
      ),
    );
  }

  String _subtitle() {
    if (game.isWaiting) return 'Code: ${game.code}';
    if (game.isActive) {
      final last = game.lastMoveSan != null
          ? ' · laatste zet ${game.lastMoveSan}'
          : '';
      return '${game.moves.length} zetten$last';
    }
    return _resultText();
  }

  String _resultText() {
    final reason = switch (game.endReason) {
      'checkmate' => 'schaakmat',
      'stalemate' => 'pat',
      'resign' => 'opgegeven',
      _ => 'remise',
    };
    if (game.isDraw) return 'Remise ($reason)';
    return game.winnerUid == myUid
        ? 'Gewonnen ($reason)'
        : 'Verloren ($reason)';
  }

  Widget? _trailing(ThemeData theme) {
    if (game.isWaiting) {
      return const Chip(label: Text('Wacht'));
    }
    if (game.isActive) {
      return game.isMyTurn(myUid)
          ? Chip(
              label: const Text('Jouw beurt'),
              backgroundColor: theme.colorScheme.primaryContainer,
            )
          : const Chip(label: Text('Tegenstander'));
    }
    final change = game.eloChangeFor(myUid);
    if (change == null) return null;
    return Text(
      change >= 0 ? '+$change' : '$change',
      style: theme.textTheme.titleMedium?.copyWith(
        color: change >= 0 ? Colors.green.shade700 : theme.colorScheme.error,
        fontWeight: FontWeight.bold,
      ),
    );
  }
}
