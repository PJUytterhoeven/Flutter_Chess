import 'package:flutter/material.dart';

import '../services/chess_rules.dart';

/// 2D-schaakbord in Flutter.
///
/// Wordt gebruikt zolang AR uit staat (zie `useAr` in config.dart) en als
/// reserve als je je geprinte bord niet bij de hand hebt.
/// Werkt met dezelfde "tik op een vak"-logica als de AR-view in Unity.
class ChessBoard extends StatelessWidget {
  final String fen;

  /// true = zwart onderaan (als jij zwart speelt).
  final bool flipped;
  final String? selectedSquare;
  final List<String> targets;

  /// bv. 'e2e4'
  final String? lastMove;
  final ValueChanged<String> onSquareTap;

  const ChessBoard({
    super.key,
    required this.fen,
    required this.onSquareTap,
    this.flipped = false,
    this.selectedSquare,
    this.targets = const [],
    this.lastMove,
  });

  static const Map<String, String> symbols = {
    'K': '♔', 'Q': '♕', 'R': '♖', 'B': '♗', 'N': '♘', 'P': '♙', //
    'k': '♚', 'q': '♛', 'r': '♜', 'b': '♝', 'n': '♞', 'p': '♟',
  };

  @override
  Widget build(BuildContext context) {
    final pieces = ChessRules.board(fen);
    final lastFrom = lastMove?.substring(0, 2);
    final lastTo = lastMove?.substring(2, 4);

    return AspectRatio(
      aspectRatio: 1,
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0xFF5D3A1A), width: 6),
        ),
        child: GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 8,
          ),
          itemCount: 64,
          itemBuilder: (context, index) {
            final row = index ~/ 8;
            final col = index % 8;
            final rank = flipped ? row + 1 : 8 - row;
            final file = flipped ? 7 - col : col;
            final square = '${ChessRules.files[file]}$rank';
            final isLight = (file + rank) % 2 == 1;
            final piece = pieces[square];

            Color color = isLight
                ? const Color(0xFFF0D9B5)
                : const Color(0xFFB58863);
            if (square == lastFrom || square == lastTo) {
              color = Color.alphaBlend(
                Colors.yellow.withValues(alpha: 0.4),
                color,
              );
            }
            if (square == selectedSquare) {
              color = Color.alphaBlend(
                Colors.green.withValues(alpha: 0.5),
                color,
              );
            }

            return GestureDetector(
              onTap: () => onSquareTap(square),
              child: Container(
                color: color,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (piece != null)
                      FittedBox(
                        child: Text(
                          symbols[piece]!,
                          style: const TextStyle(
                            fontSize: 40,
                            color: Colors.black,
                          ),
                        ),
                      ),
                    if (targets.contains(square))
                      Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          color: Colors.green.withValues(alpha: 0.7),
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
