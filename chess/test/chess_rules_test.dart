import 'package:flutter_chess/models/chess_game.dart';
import 'package:flutter_chess/services/chess_rules.dart';
import 'package:flutter_chess/services/elo_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const start = ChessGame.startFen;

  test('pion e2 mag naar e3 en e4', () {
    expect(ChessRules.legalTargets(start, 'e2')..sort(), ['e3', 'e4']);
  });

  test('kleur van stukken', () {
    expect(ChessRules.pieceColorAt(start, 'e1'), 'w');
    expect(ChessRules.pieceColorAt(start, 'e8'), 'b');
    expect(ChessRules.pieceColorAt(start, 'e4'), isNull);
  });

  test('geldige en ongeldige zet', () {
    final result = ChessRules.tryMove(start, 'g1', 'f3');
    expect(result, isNotNull);
    expect(result!.san, 'Nf3');
    expect(result.uci, 'g1f3');
    expect(result.turn, 'b');
    expect(ChessRules.tryMove(start, 'e2', 'e5'), isNull);
  });

  test('schaakmat (gekkenmat)', () {
    var fen = start;
    for (final m in [
      ['f2', 'f3'],
      ['e7', 'e5'],
      ['g2', 'g4'],
    ]) {
      fen = ChessRules.tryMove(fen, m[0], m[1])!.fen;
    }
    final mate = ChessRules.tryMove(fen, 'd8', 'h4')!;
    expect(mate.isCheckmate, isTrue);
    expect(mate.isGameOver, isTrue);
    expect(mate.san, 'Qh4#');
  });

  test('promotie', () {
    const fen = '8/P7/8/8/8/8/8/k6K w - - 0 1';
    expect(ChessRules.isPromotion(fen, 'a7', 'a8'), isTrue);
    expect(ChessRules.tryMove(fen, 'a7', 'a8'), isNull);
    final result = ChessRules.tryMove(fen, 'a7', 'a8', promotion: 'q')!;
    expect(result.uci, 'a7a8q');
    expect(ChessRules.board(result.fen)['a8'], 'Q');
  });

  test('bord uit FEN', () {
    final board = ChessRules.board(start);
    expect(board.length, 32);
    expect(board['e1'], 'K');
    expect(board['d8'], 'q');
  });

  test('ELO', () {
    expect(EloService.ratingChange(1200, 1200, 1), 16);
    expect(EloService.ratingChange(1200, 1200, 0.5), 0);
    expect(EloService.ratingChange(1400, 1200, 1), lessThan(16));
  });
}
