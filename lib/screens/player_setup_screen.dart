import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/game_provider.dart';
import 'game_screen.dart';

class PlayerSetupScreen extends StatefulWidget {
  const PlayerSetupScreen({super.key});

  @override
  State<PlayerSetupScreen> createState() => _PlayerSetupScreenState();
}

class _PlayerSetupScreenState extends State<PlayerSetupScreen> {
  final TextEditingController _nameController = TextEditingController();
  int _selectedStartingScore = 501;

  /// Feature 5: legs-to-win selector (best of 1, 3, 5, 7).
  int _legsToWin = 1;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _addPlayer() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Wprowadź nazwę gracza')),
      );
      return;
    }

    final gameProvider = Provider.of<GameProvider>(context, listen: false);
    gameProvider.addPlayer(name, _selectedStartingScore);
    _nameController.clear();
  }

  void _startGame() {
    final gameProvider = Provider.of<GameProvider>(context, listen: false);
    if (gameProvider.players.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Dodaj przynajmniej jednego gracza')),
      );
      return;
    }

    gameProvider.startGame(legsToWin: _legsToWin);
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const GameScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dart Scoring App'),
        centerTitle: true,
      ),
      body: Consumer<GameProvider>(
        builder: (context, gameProvider, child) {
          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Konfiguracja graczy',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),

                // Starting score (using SegmentedButton to avoid deprecated RadioListTile)
                const Text(
                  'Punktacja startowa:',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 8),
                SegmentedButton<int>(
                  segments: const [
                    ButtonSegment<int>(value: 301, label: Text('301')),
                    ButtonSegment<int>(value: 501, label: Text('501')),
                  ],
                  selected: {_selectedStartingScore},
                  onSelectionChanged: (Set<int> selection) {
                    setState(() => _selectedStartingScore = selection.first);
                  },
                  style: SegmentedButton.styleFrom(
                    selectedBackgroundColor:
                        Theme.of(context).colorScheme.primary,
                    selectedForegroundColor: Colors.white,
                  ),
                ),
                const SizedBox(height: 16),

                // Feature 5: Legs to win
                const Text(
                  'Legi do wygrania (Best of):',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [1, 3, 5, 7].map((legs) {
                    final isSelected = _legsToWin == legs;
                    return ChoiceChip(
                      label: Text('$legs'),
                      selected: isSelected,
                      selectedColor:
                          Theme.of(context).colorScheme.primary,
                      labelStyle: TextStyle(
                        color: isSelected ? Colors.white : Colors.white70,
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                      onSelected: (_) => setState(() => _legsToWin = legs),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),

                // Player name input
                TextField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Nazwa gracza',
                    border: OutlineInputBorder(),
                    hintText: 'Wprowadź nazwę gracza',
                  ),
                  onSubmitted: (_) => _addPlayer(),
                ),
                const SizedBox(height: 16),

                ElevatedButton(
                  onPressed: _addPlayer,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: const Text('Dodaj gracza'),
                ),
                const SizedBox(height: 16),

                const Text(
                  'Gracze:',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 8),

                Expanded(
                  child: gameProvider.players.isEmpty
                      ? const Center(
                          child: Text(
                            'Brak dodanych graczy',
                            style: TextStyle(color: Colors.grey),
                          ),
                        )
                      : ListView.builder(
                          itemCount: gameProvider.players.length,
                          itemBuilder: (context, index) {
                            final player = gameProvider.players[index];
                            return Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: ListTile(
                                title: Text(player.name),
                                subtitle:
                                    Text('Start: ${player.startingScore}'),
                                trailing: IconButton(
                                  icon: const Icon(Icons.delete),
                                  onPressed: () =>
                                      gameProvider.removePlayer(player.id),
                                ),
                              ),
                            );
                          },
                        ),
                ),

                const SizedBox(height: 16),

                ElevatedButton(
                  onPressed:
                      gameProvider.players.isEmpty ? null : _startGame,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    backgroundColor: Colors.green,
                  ),
                  child: const Text(
                    'Rozpocznij grę',
                    style: TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
