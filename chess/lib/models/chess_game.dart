import 'package:cloud_firestore/cloud_firestore.dart';

/// Status van een partij.
class GameStatus {
  static const String waiting = 'waiting'; // wacht op tegenstander (lobby)
  static const String active = 'active'; // partij bezig
  static const String finished = 'finished'; // partij gedaan
  static const String cancelled = 'cancelled'; // geannuleerd in de lobby
}

/// Een partij, opgeslagen in `games/{gameId}`.
///
/// Velden uit het plan: code, whiteUid, blackUid, fen, moves, lastMove, turn,
/// status, winnerUid. Extra velden: players (om "mijn partijen" op te vragen),
/// namen van beide spelers, endReason, ELO-wijziging en tijdstippen.
class ChessGame {
  static const String startFen =
      'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1';

  final String id;
  final String code;
  final String whiteUid;
  final String? blackUid;
  final String whiteName;
  final String? blackName;
  final List<String> players;
  final String fen;

  /// Alle zetten in SAN-notatie, bv. ['e4', 'e5', 'Nf3'].
  final List<String> moves;

  /// Laatste zet als "van-naar", bv. 'e2e4' of 'e7e8q' (promotie).
  /// Unity gebruikt dit om het stuk te laten bewegen.
  final String? lastMove;

  /// Laatste zet in SAN-notatie, bv. 'Nf3', voor de Flutter-balk.
  final String? lastMoveSan;

  /// 'w' of 'b'
  final String turn;
  final String status;

  /// null bij remise of zolang de partij bezig is.
  final String? winnerUid;

  /// 'checkmate', 'stalemate', 'draw', 'resign'
  final String? endReason;
  final int? whiteEloChange;
  final int? blackEloChange;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const ChessGame({
    required this.id,
    required this.code,
    required this.whiteUid,
    this.blackUid,
    required this.whiteName,
    this.blackName,
    required this.players,
    this.fen = startFen,
    this.moves = const [],
    this.lastMove,
    this.lastMoveSan,
    this.turn = 'w',
    this.status = GameStatus.waiting,
    this.winnerUid,
    this.endReason,
    this.whiteEloChange,
    this.blackEloChange,
    this.createdAt,
    this.updatedAt,
  });

  bool get isWaiting => status == GameStatus.waiting;
  bool get isActive => status == GameStatus.active;
  bool get isFinished => status == GameStatus.finished;
  bool get isDraw => isFinished && winnerUid == null;

  /// Kleur van een speler: 'w', 'b' of null als je niet meespeelt.
  String? colorOf(String uid) {
    if (uid == whiteUid) return 'w';
    if (uid == blackUid) return 'b';
    return null;
  }

  bool isMyTurn(String uid) => isActive && colorOf(uid) == turn;

  String? opponentUid(String uid) => uid == whiteUid ? blackUid : whiteUid;

  String opponentName(String uid) =>
      (uid == whiteUid ? blackName : whiteName) ?? 'Wachten op tegenstander';

  int? eloChangeFor(String uid) =>
      uid == whiteUid ? whiteEloChange : blackEloChange;

  factory ChessGame.fromMap(String id, Map<String, dynamic> data) => ChessGame(
    id: id,
    code: data['code'] as String? ?? '',
    whiteUid: data['whiteUid'] as String? ?? '',
    blackUid: data['blackUid'] as String?,
    whiteName: data['whiteName'] as String? ?? 'Wit',
    blackName: data['blackName'] as String?,
    players: List<String>.from(data['players'] as List? ?? const []),
    fen: data['fen'] as String? ?? startFen,
    moves: List<String>.from(data['moves'] as List? ?? const []),
    lastMove: data['lastMove'] as String?,
    lastMoveSan: data['lastMoveSan'] as String?,
    turn: data['turn'] as String? ?? 'w',
    status: data['status'] as String? ?? GameStatus.waiting,
    winnerUid: data['winnerUid'] as String?,
    endReason: data['endReason'] as String?,
    whiteEloChange: (data['whiteEloChange'] as num?)?.toInt(),
    blackEloChange: (data['blackEloChange'] as num?)?.toInt(),
    createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
  );

  Map<String, dynamic> toMap() => {
    'code': code,
    'whiteUid': whiteUid,
    'blackUid': blackUid,
    'whiteName': whiteName,
    'blackName': blackName,
    'players': players,
    'fen': fen,
    'moves': moves,
    'lastMove': lastMove,
    'lastMoveSan': lastMoveSan,
    'turn': turn,
    'status': status,
    'winnerUid': winnerUid,
    'endReason': endReason,
    'whiteEloChange': whiteEloChange,
    'blackEloChange': blackEloChange,
  };
}
