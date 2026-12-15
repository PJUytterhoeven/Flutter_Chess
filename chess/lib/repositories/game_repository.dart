import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/chess_game.dart';
import '../models/player.dart';
import '../services/chess_rules.dart';
import '../services/elo_service.dart';

/// Fout met een boodschap die we aan de gebruiker kunnen tonen.
class GameException implements Exception {
  final String message;
  GameException(this.message);

  @override
  String toString() => message;
}

/// Leest en schrijft partijen in de collectie `games`.
///
/// Elke zet gaat via een transactie: Flutter controleert de zet met
/// [ChessRules], schrijft de nieuwe stand en past bij het einde van de
/// partij meteen de ELO en statistieken van beide spelers aan.
class GameRepository {
  final games = FirebaseFirestore.instance.collection('games');
  final users = FirebaseFirestore.instance.collection('users');

  String get uid => FirebaseAuth.instance.currentUser!.uid;

  // ---------------------------------------------------------------------------
  // Lezen
  // ---------------------------------------------------------------------------

  Stream<ChessGame?> watchGame(String gameId) {
    return games.doc(gameId).snapshots().map((snapshot) {
      final data = snapshot.data();
      if (data == null) return null;
      return ChessGame.fromMap(snapshot.id, data);
    });
  }

  /// Alle partijen waarin ik meespeel (nieuwste eerst).
  /// We sorteren in Dart, zo is er geen samengestelde index nodig.
  Stream<List<ChessGame>> watchMyGames() {
    return games.where('players', arrayContains: uid).snapshots().map((
      snapshot,
    ) {
      final list = snapshot.docs
          .map((doc) => ChessGame.fromMap(doc.id, doc.data()))
          .toList();
      list.sort(
        (a, b) => (b.updatedAt ?? DateTime(2000)).compareTo(
          a.updatedAt ?? DateTime(2000),
        ),
      );
      return list;
    });
  }

  // ---------------------------------------------------------------------------
  // Lobby
  // ---------------------------------------------------------------------------

  /// Maakt een nieuwe partij aan. De maker speelt met wit.
  /// Geeft het id van de partij terug.
  Future<String> createGame(Player me) async {
    final code = await _generateUniqueCode();
    final game = ChessGame(
      id: '',
      code: code,
      whiteUid: me.id,
      whiteName: me.displayName,
      players: [me.id],
    );
    final doc = await games.add({
      ...game.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return doc.id;
  }

  /// Zoekt een wachtende partij met deze code en neemt plaats als zwart.
  /// Geeft het id van de partij terug.
  Future<String> joinGame(String code, Player me) async {
    final query = await games
        .where('code', isEqualTo: code.trim().toUpperCase())
        .where('status', isEqualTo: GameStatus.waiting)
        .limit(1)
        .get();
    if (query.docs.isEmpty) {
      throw GameException('Geen open partij gevonden met code $code.');
    }
    final gameRef = query.docs.first.reference;

    await FirebaseFirestore.instance.runTransaction((transaction) async {
      final snapshot = await transaction.get(gameRef);
      final game = ChessGame.fromMap(snapshot.id, snapshot.data()!);
      if (!game.isWaiting) {
        throw GameException('Deze partij is al begonnen.');
      }
      if (game.whiteUid == me.id) {
        throw GameException('Je kan niet tegen jezelf spelen.');
      }
      transaction.update(gameRef, {
        'blackUid': me.id,
        'blackName': me.displayName,
        'players': [game.whiteUid, me.id],
        'status': GameStatus.active,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
    return gameRef.id;
  }

  /// Annuleert een partij die nog in de lobby staat.
  Future<void> cancelGame(String gameId) {
    return games.doc(gameId).update({
      'status': GameStatus.cancelled,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // ---------------------------------------------------------------------------
  // Spelen
  // ---------------------------------------------------------------------------

  /// Speelt een zet. Gooit een [GameException] als de zet niet mag.
  Future<void> makeMove(
    String gameId,
    String from,
    String to, {
    String? promotion,
  }) async {
    final gameRef = games.doc(gameId);

    await FirebaseFirestore.instance.runTransaction((transaction) async {
      final snapshot = await transaction.get(gameRef);
      final game = ChessGame.fromMap(snapshot.id, snapshot.data()!);

      if (!game.isActive) throw GameException('De partij is niet bezig.');
      if (!game.isMyTurn(uid)) throw GameException('Je bent niet aan zet.');

      final result = ChessRules.tryMove(
        game.fen,
        from,
        to,
        promotion: promotion,
      );
      if (result == null) throw GameException('Deze zet mag niet.');

      final update = <String, dynamic>{
        'fen': result.fen,
        'moves': [...game.moves, result.san],
        'lastMove': result.uci,
        'lastMoveSan': result.san,
        'turn': result.turn,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (result.isGameOver) {
        final winnerUid = result.isCheckmate ? uid : null;
        final reason = result.isCheckmate
            ? 'checkmate'
            : (result.isStalemate ? 'stalemate' : 'draw');
        await _finishGame(transaction, game, winnerUid, reason, update);
      }

      transaction.update(gameRef, update);
    });
  }

  /// Opgeven: de tegenstander wint.
  Future<void> resign(String gameId) async {
    final gameRef = games.doc(gameId);

    await FirebaseFirestore.instance.runTransaction((transaction) async {
      final snapshot = await transaction.get(gameRef);
      final game = ChessGame.fromMap(snapshot.id, snapshot.data()!);
      if (!game.isActive) return;

      final update = <String, dynamic>{
        'updatedAt': FieldValue.serverTimestamp(),
      };
      await _finishGame(
        transaction,
        game,
        game.opponentUid(uid),
        'resign',
        update,
      );
      transaction.update(gameRef, update);
    });
  }

  /// Zet de partij op "finished" en past ELO en statistieken aan.
  /// Let op: in een transactie moeten alle reads vóór de writes gebeuren.
  Future<void> _finishGame(
    Transaction transaction,
    ChessGame game,
    String? winnerUid,
    String reason,
    Map<String, dynamic> update,
  ) async {
    final whiteRef = users.doc(game.whiteUid);
    final blackRef = users.doc(game.blackUid);
    final whiteSnapshot = await transaction.get(whiteRef);
    final blackSnapshot = await transaction.get(blackRef);
    final white = Player.fromMap(whiteRef.id, whiteSnapshot.data() ?? {});
    final black = Player.fromMap(blackRef.id, blackSnapshot.data() ?? {});

    // Score vanuit wit: 1 = wit wint, 0.5 = remise, 0 = zwart wint
    final double whiteScore = winnerUid == null
        ? 0.5
        : (winnerUid == white.id ? 1 : 0);
    final whiteChange = EloService.ratingChange(
      white.elo,
      black.elo,
      whiteScore,
    );
    final blackChange = -whiteChange;

    update.addAll({
      'status': GameStatus.finished,
      'winnerUid': winnerUid,
      'endReason': reason,
      'whiteEloChange': whiteChange,
      'blackEloChange': blackChange,
    });

    transaction.set(
      whiteRef,
      _statsUpdate(white.elo + whiteChange, whiteScore),
      SetOptions(merge: true),
    );
    transaction.set(
      blackRef,
      _statsUpdate(black.elo + blackChange, 1 - whiteScore),
      SetOptions(merge: true),
    );
  }

  Map<String, dynamic> _statsUpdate(int newElo, double score) {
    return {
      'elo': newElo,
      if (score == 1) 'wins': FieldValue.increment(1),
      if (score == 0) 'losses': FieldValue.increment(1),
      if (score == 0.5) 'draws': FieldValue.increment(1),
    };
  }

  // ---------------------------------------------------------------------------
  // Hulpfuncties
  // ---------------------------------------------------------------------------

  /// Code van 6 tekens zonder verwarrende tekens (geen 0/O, 1/I).
  Future<String> _generateUniqueCode() async {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final random = Random();
    while (true) {
      final code = List.generate(
        6,
        (_) => chars[random.nextInt(chars.length)],
      ).join();
      final existing = await games
          .where('code', isEqualTo: code)
          .where('status', isEqualTo: GameStatus.waiting)
          .limit(1)
          .get();
      if (existing.docs.isEmpty) return code;
    }
  }
}
