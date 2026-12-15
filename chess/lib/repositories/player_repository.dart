import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/player.dart';

/// Leest en schrijft spelers in de collectie `users`.
class PlayerRepository {
  final users = FirebaseFirestore.instance.collection('users');

  String get uid => FirebaseAuth.instance.currentUser!.uid;

  /// Maakt het profiel aan bij registratie.
  Future<void> createPlayer(String uid, String displayName) {
    final player = Player(id: uid, displayName: displayName);
    return users.doc(uid).set(player.toMap());
  }

  /// Zorgt dat er een profiel bestaat (bv. als het account in de
  /// Firebase console werd aangemaakt).
  /// We gebruiken een transactie, zodat dit nooit het profiel overschrijft
  /// dat net bij registratie werd aangemaakt.
  Future<void> ensurePlayer(User user) {
    final ref = users.doc(user.uid);
    return FirebaseFirestore.instance.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);
      if (!snapshot.exists) {
        final name =
            user.displayName ?? user.email?.split('@').first ?? 'Speler';
        transaction.set(ref, Player(id: user.uid, displayName: name).toMap());
      }
    });
  }

  Stream<Player?> watchPlayer(String uid) {
    return users.doc(uid).snapshots().map((snapshot) {
      final data = snapshot.data();
      if (data == null) return null;
      return Player.fromMap(snapshot.id, data);
    });
  }

  Future<Player?> fetchPlayer(String uid) async {
    final snapshot = await users.doc(uid).get();
    final data = snapshot.data();
    if (data == null) return null;
    return Player.fromMap(snapshot.id, data);
  }

  /// Ranking: alle spelers gesorteerd op ELO (hoogste eerst).
  Stream<List<Player>> watchRanking() {
    return users
        .orderBy('elo', descending: true)
        .limit(100)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => Player.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  Future<void> updateDisplayName(String displayName) {
    return users.doc(uid).update({'displayName': displayName});
  }
}
