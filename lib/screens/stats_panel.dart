import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/game_provider.dart';
import '../models/statistics.dart';

class StatsPanel extends StatelessWidget {
  final bool isCollapsible;
  
  const StatsPanel({
    super.key,
    this.isCollapsible = true,
  });
  
  @override
  Widget build(BuildContext context) {
    return Consumer<GameProvider>(
      builder: (context, gameProvider, child) {
        if (gameProvider.players.isEmpty) {
          return const SizedBox.shrink();
        }
        
        if (isCollapsible) {
          return ExpansionTile(
            title: const Text(
              'Statistics',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            initiallyExpanded: false,
            children: [
              _buildStatsContent(context, gameProvider),
            ],
          );
        } else {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Statistics',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              _buildStatsContent(context, gameProvider),
            ],
          );
        }
      },
    );
  }
  
  Widget _buildStatsContent(BuildContext context, GameProvider gameProvider) {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: gameProvider.players.length,
      itemBuilder: (context, index) {
        final player = gameProvider.players[index];
        final stats = Statistics.getPlayerStats(player);
        final isCurrentPlayer = index == gameProvider.currentPlayerIndex;
        
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          color: isCurrentPlayer 
              ? Theme.of(context).colorScheme.primaryContainer.withOpacity(0.3)
              : null,
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      player.name,
                      style: TextStyle(
                        fontSize: 16,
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
                          'CURRENT',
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
                const SizedBox(height: 12),
                
                // Three-Dart Average
                _buildStatRow(
                  'Three-Dart Average',
                  '${stats['threeDartAverage']} (PPD: ${stats['ppd']}, MPR: ${stats['mpr']})',
                ),
                const SizedBox(height: 8),
                
                // First 9 Average
                _buildStatRow(
                  'First 9 Average',
                  stats['first9Average'] as String,
                ),
                const SizedBox(height: 8),
                
                // Checkout Percentage
                _buildStatRow(
                  'Checkout %',
                  '${stats['checkoutPercentage']} (${stats['checkoutSuccesses']}/${stats['checkoutAttempts']})',
                ),
                const SizedBox(height: 8),
                
                // High Scores
                Wrap(
                  spacing: 16,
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
  }
  
  Widget _buildStatRow(String label, String value) {
    return Row(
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
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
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

