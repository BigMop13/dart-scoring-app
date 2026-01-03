import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/game_provider.dart';
import '../utils/dart_math.dart';
import 'scoreboard_widget.dart';
import 'player_setup_screen.dart';
import 'stats_screen.dart';

class DartScore {
  final String notation; // e.g., "T20", "D19", "S5", "BULL"
  final int value;
  
  DartScore({required this.notation, required this.value});
  
  @override
  String toString() => notation;
  
  bool get isDouble => notation.startsWith('D') || notation == 'BULL';
}

class _DartInput {
  DartScore? dart1;
  DartScore? dart2;
  DartScore? dart3;
  
  int get totalScore {
    return (dart1?.value ?? 0) + (dart2?.value ?? 0) + (dart3?.value ?? 0);
  }
  
  bool get isComplete => dart1 != null && dart2 != null && dart3 != null;
  
  void clear() {
    dart1 = null;
    dart2 = null;
    dart3 = null;
  }
  
  void addDart(DartScore dart) {
    if (dart1 == null) {
      dart1 = dart;
    } else if (dart2 == null) {
      dart2 = dart;
    } else if (dart3 == null) {
      dart3 = dart;
    }
  }
  
  int get dartCount {
    int count = 0;
    if (dart1 != null) count++;
    if (dart2 != null) count++;
    if (dart3 != null) count++;
    return count;
  }
  
  DartScore? get lastDart => dart3 ?? dart2 ?? dart1;
}

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  final _DartInput _currentTurn = _DartInput();
  String _selectedMode = 'S'; // S, D, T for Singles, Doubles, Triples
  int _lastPlayerIndex = -1;
  
  void _checkTurnChange(int currentPlayerIndex) {
    if (_lastPlayerIndex != -1 && _lastPlayerIndex != currentPlayerIndex) {
      setState(() {
        _currentTurn.clear();
      });
    }
    _lastPlayerIndex = currentPlayerIndex;
  }
  
  void _addDart(DartScore dart, GameProvider gameProvider) {
    if (_currentTurn.isComplete) return;
    
    // Haptic feedback
    HapticFeedback.lightImpact();
    
    setState(() {
      _currentTurn.addDart(dart);
    });
    
    final currentPlayer = gameProvider.currentPlayer;
    if (currentPlayer == null) return;
    
    // Calculate what the score would be after this dart
    final currentScore = currentPlayer.currentScore;
    final turnScore = _currentTurn.totalScore;
    final newScore = currentScore - turnScore;
    
    // Check if this dart would result in a checkout
    if (newScore == 0 && dart.isDouble) {
      // Valid checkout - submit immediately
      _submitTurn(gameProvider, isCheckout: true);
      return;
    }
    
    // Check if this would be a bust
    if (DartMath.isBust(currentScore, turnScore)) {
      // Submit turn (will show bust overlay)
      _submitTurn(gameProvider);
      return;
    }
    
    // Auto-submit after 3 darts
    if (_currentTurn.isComplete) {
      Future.delayed(const Duration(milliseconds: 300), () {
        if (mounted) {
          _submitTurn(gameProvider);
        }
      });
    }
  }
  
  void _submitTurn(GameProvider gameProvider, {bool isCheckout = false}) {
    if (_currentTurn.dartCount == 0) return;
    
    final currentPlayer = gameProvider.currentPlayer;
    if (currentPlayer == null) return;
    
    // Check if this turn would result in a checkout
    final newScore = currentPlayer.currentScore - _currentTurn.totalScore;
    if (newScore == 0) {
      // Verify the last dart is a double
      final lastDart = _currentTurn.lastDart;
      if (lastDart != null && !lastDart.isDouble) {
        // Invalid checkout - treat as bust
        gameProvider.submitScore(_currentTurn.totalScore);
        setState(() {
          _currentTurn.clear();
        });
        return;
      }
      isCheckout = true;
    }
    
    final wasBust = DartMath.isBust(currentPlayer.currentScore, _currentTurn.totalScore);
    
    gameProvider.submitScore(_currentTurn.totalScore, isCheckout: isCheckout);
    
    setState(() {
      _currentTurn.clear();
    });
    
    // Auto-advance logic
    if (isCheckout) {
      // Game finished, no advance needed
      return;
    } else if (wasBust) {
      // Bust overlay will handle the advance after delay
      return;
    } else {
      // Normal turn - auto-advance after brief delay
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted && !gameProvider.isGameFinished) {
          gameProvider.autoAdvanceTurn();
        }
      });
    }
  }
  
  Widget _buildDartDisplay(DartScore? dart, int position) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: 60,
      height: 60,
      decoration: BoxDecoration(
        color: dart != null 
            ? Theme.of(context).colorScheme.primaryContainer
            : Theme.of(context).colorScheme.surface,
        border: Border.all(
          color: dart != null 
              ? Theme.of(context).colorScheme.primary
              : Colors.grey.shade700,
          width: 2,
        ),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Center(
        child: Text(
          dart?.notation ?? '-',
          style: TextStyle(
            fontSize: dart != null ? 14 : 24,
            fontWeight: FontWeight.bold,
            color: dart != null 
                ? Theme.of(context).colorScheme.primary
                : Colors.grey.shade500,
          ),
        ),
      ),
    );
  }
  
  Widget _buildDartButton(int number, String mode, GameProvider gameProvider) {
    String label;
    int value;
    
    switch (mode) {
      case 'S':
        label = number == 25 ? 'BULL' : 'S$number';
        value = number == 25 ? 25 : number;
        break;
      case 'D':
        label = number == 25 ? 'BULL' : 'D$number';
        value = number == 25 ? 50 : number * 2;
        break;
      case 'T':
        label = 'T$number';
        value = number * 3;
        break;
      default:
        label = '$number';
        value = number;
    }
    
    return Padding(
      padding: const EdgeInsets.all(2.0),
      child: ElevatedButton(
        onPressed: () => _addDart(
          DartScore(notation: label, value: value),
          gameProvider,
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: Theme.of(context).colorScheme.surface,
          foregroundColor: Colors.white,
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dart Scoring'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.bar_chart),
            tooltip: 'Statystyki',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const StatsScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Nowa gra',
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Nowa gra?'),
                  content: const Text('Czy na pewno chcesz rozpocząć nową grę? Wszystkie postępy zostaną utracone.'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Anuluj'),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.of(context).pop();
                        Provider.of<GameProvider>(context, listen: false).newGame();
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(builder: (_) => const PlayerSetupScreen()),
                        );
                      },
                      child: const Text('Nowa gra'),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
      body: Consumer<GameProvider>(
        builder: (context, gameProvider, child) {
          if (!gameProvider.isGameActive && !gameProvider.isGameFinished) {
            return const Center(
              child: Text('Gra nie rozpoczęta'),
            );
          }
          
          final currentPlayer = gameProvider.currentPlayer;
          if (currentPlayer == null) {
            return const Center(
              child: Text('Brak graczy'),
            );
          }
          
          // Check if turn changed and clear input if needed
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _checkTurnChange(gameProvider.currentPlayerIndex);
          });
          
          // Calculate real-time checkout suggestion
          // Show suggestion based on current score (before turn), updating as darts are added
          final currentScore = currentPlayer.currentScore;
          final turnScore = _currentTurn.totalScore;
          final projectedScore = currentScore - turnScore;
          
          // Get checkout suggestion for the score after this turn (real-time update)
          final checkoutSuggestion = projectedScore >= 2 && projectedScore <= 170
              ? gameProvider.getCheckoutSuggestionForScore(projectedScore)
              : null;
          
          final bustMessage = gameProvider.bustMessage;
          final showBustOverlay = gameProvider.showBustOverlay;
          
          return Stack(
            children: [
              Column(
                children: [
                  // Wynik ogólny aktywnego gracza (NAJWAŻNIEJSZY ELEMENT)
                  Expanded(
                    flex: 2,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            currentPlayer.name,
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              color: Colors.grey.shade400,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${currentPlayer.currentScore}',
                            style: Theme.of(context).textTheme.displayLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.primary,
                              fontSize: 72,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  
                  // Aktualna tura
                  Flexible(
                    flex: 1,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'Aktualna tura',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _buildDartDisplay(_currentTurn.dart1, 1),
                              const SizedBox(width: 6),
                              _buildDartDisplay(_currentTurn.dart2, 2),
                              const SizedBox(width: 6),
                              _buildDartDisplay(_currentTurn.dart3, 3),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Suma: ${_currentTurn.totalScore}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  
                  // Podpowiedź zamknięcia (tylko jeśli wynik <= 170)
                  if (checkoutSuggestion != null && 
                      projectedScore >= 2 && 
                      projectedScore <= 170 &&
                      !gameProvider.isGameFinished)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
                        decoration: BoxDecoration(
                          color: Colors.orange.withOpacity(0.2),
                          border: Border.all(
                            color: Colors.orange,
                            width: 2,
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Zamknięcie (${projectedScore})',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w500,
                                color: Colors.orange.shade700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              checkoutSuggestion.path,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Colors.orange.shade900,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  
                  // Wybór typu rzutki
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 2),
                    child: Row(
                      children: [
                        Expanded(
                          child: _buildModeButton('S', 'Pojedyncze', _selectedMode == 'S'),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildModeButton('D', 'Podwójne', _selectedMode == 'D'),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildModeButton('T', 'Potrójne', _selectedMode == 'T'),
                        ),
                      ],
                    ),
                  ),
                  
                  // Compact Keypad
                  Expanded(
                    flex: 3,
                    child: Padding(
                      padding: const EdgeInsets.all(4.0),
                      child: GridView.builder(
                        physics: const NeverScrollableScrollPhysics(),
                        shrinkWrap: true,
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 5,
                          crossAxisSpacing: 3,
                          mainAxisSpacing: 3,
                          childAspectRatio: 1.2,
                        ),
                        itemCount: 21, // 1-20 + Bull
                        itemBuilder: (context, index) {
                          if (index == 20) {
                            return _buildDartButton(25, _selectedMode, gameProvider);
                          }
                          return _buildDartButton(index + 1, _selectedMode, gameProvider);
                        },
                      ),
                    ),
                  ),
                ],
              ),
              
              // Overlay Fura
              if (showBustOverlay)
                Container(
                  color: Colors.black.withOpacity(0.8),
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.close,
                          size: 80,
                          color: Colors.red,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          bustMessage ?? 'Fura!',
                          style: const TextStyle(
                            fontSize: 48,
                            fontWeight: FontWeight.bold,
                            color: Colors.red,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              
              // Overlay Koniec gry
              if (gameProvider.isGameFinished)
                Container(
                  color: Colors.black.withOpacity(0.9),
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.emoji_events,
                          size: 80,
                          color: Colors.amber,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          '${currentPlayer.name} WYGRYWA!',
                          style: const TextStyle(
                            fontSize: 36,
                            fontWeight: FontWeight.bold,
                            color: Colors.amber,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
  
  Widget _buildModeButton(String mode, String label, bool isSelected) {
    return ElevatedButton(
      onPressed: () {
        HapticFeedback.selectionClick();
        setState(() {
          _selectedMode = mode;
        });
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: isSelected 
            ? Theme.of(context).colorScheme.primary
            : Theme.of(context).colorScheme.surface,
        foregroundColor: isSelected ? Colors.white : null,
        padding: const EdgeInsets.symmetric(vertical: 10),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          fontSize: 12,
        ),
      ),
    );
  }
}
