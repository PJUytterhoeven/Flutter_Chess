import 'package:flutter/material.dart';

import '../models/player.dart';
import '../repositories/player_repository.dart';
import '../services/auth_service.dart';

/// Profiel: eigen statistieken, naam aanpassen en uitloggen.
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final authService = AuthService();
  final playerRepository = PlayerRepository();
  late final Stream<Player?> playerStream;

  @override
  void initState() {
    super.initState();
    playerStream = playerRepository.watchPlayer(playerRepository.uid);
  }

  Future<void> _editName(Player player) async {
    final controller = TextEditingController(text: player.displayName);
    final newName = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Spelersnaam'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Annuleren'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text.trim()),
            child: const Text('Opslaan'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (newName == null || newName.length < 2) return;
    await playerRepository.updateDisplayName(newName);
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Naam opgeslagen')));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return StreamBuilder<Player?>(
      stream: playerStream,
      builder: (context, snapshot) {
        final player = snapshot.data;
        if (player == null) {
          return const Center(child: CircularProgressIndicator());
        }

        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            CircleAvatar(
              radius: 44,
              child: Text(
                player.displayName.substring(0, 1).toUpperCase(),
                style: theme.textTheme.headlineLarge,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(player.displayName, style: theme.textTheme.headlineSmall),
                IconButton(
                  tooltip: 'Naam aanpassen',
                  onPressed: () => _editName(player),
                  icon: const Icon(Icons.edit),
                ),
              ],
            ),
            Text(
              authService.currentUser?.email ?? '',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            Card(
              color: theme.colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text('ELO', style: theme.textTheme.titleMedium),
                    Text(
                      '${player.elo}',
                      style: theme.textTheme.displaySmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _StatCard(label: 'Gewonnen', value: player.wins),
                _StatCard(label: 'Verloren', value: player.losses),
                _StatCard(label: 'Remise', value: player.draws),
              ],
            ),
            const SizedBox(height: 32),
            OutlinedButton.icon(
              onPressed: authService.signOut,
              icon: const Icon(Icons.logout),
              label: const Text('Uitloggen'),
            ),
          ],
        );
      },
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final int value;

  const _StatCard({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            children: [
              Text('$value', style: theme.textTheme.headlineSmall),
              Text(label),
            ],
          ),
        ),
      ),
    );
  }
}
