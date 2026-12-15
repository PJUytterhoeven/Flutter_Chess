import 'package:flutter/material.dart';

import '../models/chess_game.dart';
import '../services/chess_rules.dart';

/// De Flutter-balk boven het speelscherm: beurt, laatste zet en opgeven.
class GameStatusBar extends StatelessWidget {
  final ChessGame game;
  final String myUid;
  final VoidCallback? onResign;

  const GameStatusBar({
    super.key,
    required this.game,
    required this.myUid,
    this.onResign,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final myTurn = game.isMyTurn(myUid);
    final myColor = game.colorOf(myUid) ?? 'w';

    final String turnText;
    if (game.isFinished) {
      turnText = game.isDraw
          ? 'Remise'
          : (game.winnerUid == myUid
                ? 'Je hebt gewonnen!'
                : 'Je hebt verloren');
    } else if (myTurn) {
      turnText = 'Jouw beurt (${ChessRules.colorName(myColor)})';
    } else {
      turnText = '${game.opponentName(myUid)} is aan zet';
    }

    return Material(
      color: myTurn
          ? theme.colorScheme.primaryContainer
          : theme.colorScheme.surfaceContainerHighest,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      turnText,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      game.lastMoveSan == null
                          ? 'Nog geen zetten'
                          : 'Laatste zet: ${game.lastMoveSan} · ${game.moves.length} zetten',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              if (game.isActive)
                OutlinedButton.icon(
                  onPressed: onResign,
                  icon: const Icon(Icons.flag),
                  label: const Text('Opgeven'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
