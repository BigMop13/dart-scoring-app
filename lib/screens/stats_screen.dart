import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/game_provider.dart';
import '../models/statistics.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Statystyki'),
        centerTitle: true,
      ),
      body: Consumer<GameProvider>(
        builder: (context, gameProvider, child) {
          if (gameProvider.players.isEmpty) {
            return const Center(
              child: Text('Brak graczy'),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: gameProvider.players.length,
            itemBuilder: (context, index) {
              final player = gameProvider.players[index];
              final stats = Statistics.getPlayerStats(player);
              final isCurrentPlayer = index == gameProvider.currentPlayerIndex;

              return Card(
                margin: const EdgeInsets.only(bottom: 16),
                color: isCurrentPlayer
                    ? Theme.of(context).colorScheme.primaryContainer.withOpacity(0.3)
                    : null,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            player.name,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: isCurrentPlayer
                                  ? Theme.of(context).colorScheme.primary
                                  : null,
                            ),
                          ),
                          if (isCurrentPlayer) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Theme.of(context).colorScheme.primary,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Text(
                                'AKTUALNY',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 16),
                      
                      // Średnia z 3 rzutek
                      _buildStatRow(
                        'Średnia z 3 rzutek (AVG)',
                        '${stats['threeDartAverage']}',
                      ),
                      const SizedBox(height: 12),
                      
                      // Średnia z pierwszych 9 rzutek
                      _buildStatRow(
                        'Średnia z pierwszych 9 rzutek',
                        '${stats['first9Average']}',
                      ),
                      const SizedBox(height: 12),
                      
                      // Procent zamknięć
                      _buildStatRow(
                        'Procent zamknięć (Double %)',
                        '${stats['checkoutPercentage']}',
                        subtitle: '(${stats['checkoutSuccesses']}/${stats['checkoutAttempts']} prób)',
                      ),
                      const SizedBox(height: 12),
                      
                      // Liczniki trafień
                      const Text(
                        'Liczniki trafień:',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 12,
                        runSpacing: 8,
                        children: [
                          _buildHighScoreChip('60+', stats['scores60Plus'] as int),
                          _buildHighScoreChip('100+', stats['scores100Plus'] as int),
                          _buildHighScoreChip('140+', stats['scores140Plus'] as int),
                          _buildHighScoreChip('180', stats['scores180'] as int),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildStatRow(String label, String value, {String? subtitle}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
            Text(
              value,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade400,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildHighScoreChip(String label, int count) {
    return Chip(
      label: Text('$label: $count'),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      labelStyle: const TextStyle(fontSize: 12),
    );
  }
}

