import 'package:flutter/material.dart';

import '../repositories/player_repository.dart';
import '../services/auth_service.dart';
import 'games.dart';
import 'history.dart';
import 'profile.dart';
import 'ranking.dart';

/// Hoofdscherm met een navigatiebalk onderaan.
/// De tabs staan in een IndexedStack, zoals in workshop 2.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final authService = AuthService();
  final playerRepository = PlayerRepository();
  int selectedIndex = 0;

  static const titles = ['Partijen', 'Geschiedenis', 'Ranking', 'Profiel'];

  @override
  void initState() {
    super.initState();
    // Profiel aanmaken als het nog niet bestaat.
    playerRepository.ensurePlayer(authService.currentUser!);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(titles[selectedIndex]), centerTitle: true),
      body: IndexedStack(
        index: selectedIndex,
        children: const [
          GamesPage(),
          HistoryPage(),
          RankingPage(),
          ProfilePage(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: (index) => setState(() => selectedIndex = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.grid_on), label: 'Partijen'),
          NavigationDestination(
            icon: Icon(Icons.history),
            label: 'Geschiedenis',
          ),
          NavigationDestination(
            icon: Icon(Icons.leaderboard),
            label: 'Ranking',
          ),
          NavigationDestination(icon: Icon(Icons.person), label: 'Profiel'),
        ],
      ),
    );
  }
}
