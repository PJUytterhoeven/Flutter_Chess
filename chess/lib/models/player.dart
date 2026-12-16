import '../config.dart';

/// Een speler, opgeslagen in `users/{uid}`.
class Player {
  final String id;
  final String displayName;
  final int elo;
  final int wins;
  final int losses;
  final int draws;

  const Player({
    required this.id,
    required this.displayName,
    this.elo = startElo,
    this.wins = 0,
    this.losses = 0,
    this.draws = 0,
  });

  int get gamesPlayed => wins + losses + draws;

  factory Player.fromMap(String id, Map<String, dynamic> data) => Player(
    id: id,
    displayName: data['displayName'] as String? ?? 'Speler',
    elo: (data['elo'] as num?)?.toInt() ?? startElo,
    wins: (data['wins'] as num?)?.toInt() ?? 0,
    losses: (data['losses'] as num?)?.toInt() ?? 0,
    draws: (data['draws'] as num?)?.toInt() ?? 0,
  );

  Map<String, dynamic> toMap() => {
    'displayName': displayName,
    'elo': elo,
    'wins': wins,
    'losses': losses,
    'draws': draws,
  };
}
