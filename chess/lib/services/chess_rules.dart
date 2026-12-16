import 'package:chess/chess.dart' as ch;

/// Resultaat van een geldige zet.
class MoveResult {
  final String fen;
  final String san; // bv. 'Nf3'
  final String uci; // bv. 'g1f3'
  final String turn; // wie nu aan zet is: 'w' of 'b'
  final bool isCheck;
  final bool isCheckmate;
  final bool isStalemate;
  final bool isDraw; // stalemate, 50 zetten, herhaling, te weinig materiaal

  const MoveResult({
    required this.fen,
    required this.san,
    required this.uci,
    required this.turn,
    required this.isCheck,
    required this.isCheckmate,
    required this.isStalemate,
    required this.isDraw,
  });

  bool get isGameOver => isCheckmate || isDraw;
}

/// Alle schaakregels zitten in Flutter (plan: "regels in een Dart-library").
/// We gebruiken het pakket `chess` (Dart-versie van chess.js).
/// Unity toont enkel het bord en geeft door op welk vak getikt werd.
class ChessRules {
  static const List<String> files = ['a', 'b', 'c', 'd', 'e', 'f', 'g', 'h'];

  static String colorToString(ch.Color color) =>
      color == ch.Color.WHITE ? 'w' : 'b';

  /// Kleur van het stuk op een vak ('w' / 'b'), of null als het vak leeg is.
  static String? pieceColorAt(String fen, String square) {
    final piece = ch.Chess.fromFEN(fen).get(square);
    if (piece == null) return null;
    return colorToString(piece.color);
  }

  /// Alle vakken waar het stuk op [square] naartoe mag.
  static List<String> legalTargets(String fen, String square) {
    final game = ch.Chess.fromFEN(fen);
    final moves = game.moves({'square': square, 'verbose': true});
    return moves.map((move) => (move as Map)['to'] as String).toSet().toList();
  }

  /// Is dit een pion die de laatste rij bereikt (promotie)?
  static bool isPromotion(String fen, String from, String to) {
    final game = ch.Chess.fromFEN(fen);
    final moves = game.moves({'square': from, 'verbose': true});
    return moves.any(
      (move) =>
          (move as Map)['to'] == to && (move['flags'] as String).contains('p'),
    );
  }

  /// Probeert een zet. Geeft null terug als de zet niet mag.
  /// [promotion]: 'q', 'r', 'b' of 'n' (enkel nodig bij promotie).
  static MoveResult? tryMove(
    String fen,
    String from,
    String to, {
    String? promotion,
  }) {
    final game = ch.Chess.fromFEN(fen);
    final ok = game.move({
      'from': from,
      'to': to,
      if (promotion != null) 'promotion': promotion,
    });
    if (!ok) return null;

    return MoveResult(
      fen: game.fen,
      san: game.getHistory().last as String,
      uci: '$from$to${promotion ?? ''}',
      turn: colorToString(game.turn),
      isCheck: game.in_check,
      isCheckmate: game.in_checkmate,
      isStalemate: game.in_stalemate,
      isDraw: game.in_draw,
    );
  }

  /// Bord als map: vak -> stuk, bv. {'e1': 'K', 'e8': 'k'}.
  /// Hoofdletter = wit, kleine letter = zwart. Gebruikt door het 2D-bord.
  static Map<String, String> board(String fen) {
    final result = <String, String>{};
    final rows = fen.split(' ').first.split('/');
    for (var r = 0; r < 8; r++) {
      final rank = 8 - r;
      var file = 0;
      for (final char in rows[r].split('')) {
        final empty = int.tryParse(char);
        if (empty != null) {
          file += empty;
        } else {
          result['${files[file]}$rank'] = char;
          file++;
        }
      }
    }
    return result;
  }

  /// Zet 'w' / 'b' om naar een leesbare tekst.
  static String colorName(String color) => color == 'w' ? 'Wit' : 'Zwart';
}
