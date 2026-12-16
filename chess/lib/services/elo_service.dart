import 'dart:math';

import '../config.dart';

/// ELO-berekening.
///
/// score: 1 = gewonnen, 0.5 = remise, 0 = verloren (vanuit speler A).
/// Geeft de wijziging voor speler A terug (speler B krijgt het omgekeerde).
class EloService {
  static double expectedScore(int ratingA, int ratingB) {
    return 1 / (1 + pow(10, (ratingB - ratingA) / 400));
  }

  static int ratingChange(int ratingA, int ratingB, double score) {
    final expected = expectedScore(ratingA, ratingB);
    return (eloK * (score - expected)).round();
  }
}
