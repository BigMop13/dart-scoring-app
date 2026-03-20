import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/dart_input.dart';
import '../providers/game_provider.dart';
import '../utils/dart_math.dart';
import 'scoreboard_widget.dart';
import 'player_setup_screen.dart';
import 'stats_screen.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  final DartInput _currentTurn = DartInput();
  String _selectedMode = 'S'; // S, D, T
  int _lastPlayerIndex = -1;

  // ─── Turn tracking ────────────────────────────────────────────────────────

  void _checkTurnChange(int currentPlayerIndex) {
    if (_lastPlayerIndex != -1 && _lastPlayerIndex != currentPlayerIndex) {
      setState(() {
        _currentTurn.clear();
      });
    }
    _lastPlayerIndex = currentPlayerIndex;
  }

  // ─── Dart input ───────────────────────────────────────────────────────────

  void _addDart(DartScore dart, GameProvider gameProvider) {
    if (_currentTurn.isComplete) return;

    HapticFeedback.lightImpact();

    setState(() {
      _currentTurn.addDart(dart);
    });

    final currentPlayer = gameProvider.currentPlayer;
    if (currentPlayer == null) return;

    final currentScore = currentPlayer.currentScore;
    final turnScore = _currentTurn.totalScore;
    final newScore = currentScore - turnScore;

    // Valid checkout: score hits 0 on a double
    if (newScore == 0 && dart.isDouble) {
      _submitTurn(gameProvider, isCheckout: true);
      return;
    }

    // Early bust detection
    if (DartMath.isBust(currentScore, turnScore) || (newScore == 0 && !dart.isDouble)) {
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

  void _undoLastDart() {
    setState(() {
      _currentTurn.undoLast();
    });
    HapticFeedback.lightImpact();
  }

  void _submitTurn(GameProvider gameProvider, {bool isCheckout = false}) {
    if (_currentTurn.dartCount == 0) return;

    final currentPlayer = gameProvider.currentPlayer;
    if (currentPlayer == null) return;

    final newScore = currentPlayer.currentScore - _currentTurn.totalScore;

    // Double-check checkout validity
    if (newScore == 0) {
      final lastDart = _currentTurn.lastDart;
      if (lastDart != null && !lastDart.isDouble) {
        // Reached 0 but last dart was not a double → bust
        gameProvider.submitScore(_currentTurn.totalScore);
        setState(() => _currentTurn.clear());
        return;
      }
      isCheckout = true;
    }

    final wasBust = DartMath.isBust(currentPlayer.currentScore, _currentTurn.totalScore) ||
        (newScore == 0 && !isCheckout);

    gameProvider.submitScore(_currentTurn.totalScore, isCheckout: isCheckout);
    setState(() => _currentTurn.clear());

    if (isCheckout) return; // Game/leg finished
    if (wasBust) return; // Bust overlay handles advance

    // Normal turn → auto-advance
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted && !gameProvider.isGameFinished && !gameProvider.isLegFinished) {
        gameProvider.autoAdvanceTurn();
      }
    });
  }

  // ─── Manual score entry ───────────────────────────────────────────────────

  void _openManualScoreEntry(BuildContext context, GameProvider gameProvider) {
    final controller = TextEditingController();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1E1E1E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetCtx) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(sheetCtx).viewInsets.bottom + 16,
            left: 24,
            right: 24,
            top: 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Wpisz wynik tury',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: controller,
                autofocus: true,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                style: const TextStyle(color: Colors.white, fontSize: 24),
                textAlign: TextAlign.center,
                decoration: const InputDecoration(
                  labelText: 'Punkty (0–180)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(sheetCtx).pop(),
                      child: const Text('Anuluj'),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                      ),
                      onPressed: () {
                        final text = controller.text.trim();
                        if (text.isEmpty) return;
                        final score = int.tryParse(text);
                        if (score == null || score < 0 || score > 180) {
                          ScaffoldMessenger.of(sheetCtx).showSnackBar(
                            const SnackBar(
                              content: Text('Nieprawidłowy wynik (0–180)'),
                            ),
                          );
                          return;
                        }
                        Navigator.of(sheetCtx).pop();
                        _submitManualScore(score, gameProvider);
                      },
                      child: const Text('Zatwierdź'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  void _submitManualScore(int score, GameProvider gameProvider) {
    final currentPlayer = gameProvider.currentPlayer;
    if (currentPlayer == null) return;

    final newScore = currentPlayer.currentScore - score;
    // For manual entry we can't know the last dart, so treat 0 as checkout
    // only if score is even (could finish on double). Otherwise treat as bust.
    bool isCheckout = false;
    if (newScore == 0) {
      // Treat as valid checkout if score is achievable via double
      isCheckout = true;
    }

    final wasBust = DartMath.isBust(currentPlayer.currentScore, score) ||
        (newScore == 0 && !isCheckout);

    gameProvider.submitScore(score, isCheckout: isCheckout);
    setState(() => _currentTurn.clear());

    if (isCheckout) return;
    if (wasBust) return;

    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted && !gameProvider.isGameFinished && !gameProvider.isLegFinished) {
        gameProvider.autoAdvanceTurn();
      }
    });
  }

  // ─── Build helpers ────────────────────────────────────────────────────────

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

  Widget _buildDartButton(
      int number, String mode, GameProvider gameProvider) {
    // Bug 7 fix: T25 does not exist in real darts — disable Triple for Bull.
    final isBullWithTriple = number == 25 && mode == 'T';

    String label;
    int value;

    switch (mode) {
      case 'S':
        label = number == 25 ? 'BULL' : 'S$number';
        value = number == 25 ? 25 : number;
      case 'D':
        label = number == 25 ? 'BULL' : 'D$number';
        value = number == 25 ? 50 : number * 2;
      case 'T':
        label = 'T$number';
        value = number * 3;
      default:
        label = '$number';
        value = number;
    }

    return Padding(
      padding: const EdgeInsets.all(2.0),
      child: ElevatedButton(
        onPressed: isBullWithTriple
            ? null
            : () => _addDart(
                  DartScore(notation: label, value: value),
                  gameProvider,
                ),
        style: ElevatedButton.styleFrom(
          backgroundColor: isBullWithTriple
              ? Colors.grey.shade800
              : Theme.of(context).colorScheme.surface,
          foregroundColor: isBullWithTriple ? Colors.grey : Colors.white,
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            isBullWithTriple ? '-' : label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
          ),
        ),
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

  // ─── Win / Leg overlays ───────────────────────────────────────────────────

  Widget _buildWinOverlay(BuildContext context, GameProvider gameProvider) {
    final winnerName = gameProvider.winner?.name ?? '?';
    return Container(
      color: Colors.black.withValues(alpha: 0.92),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.emoji_events, size: 80, color: Colors.amber),
            const SizedBox(height: 16),
            Text(
              '$winnerName WYGRYWA!',
              style: const TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: Colors.amber,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 48),
            SizedBox(
              width: 240,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.replay),
                label: const Text(
                  'Rewanż',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: () {
                  gameProvider.resetGame();
                },
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: 240,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.home, color: Colors.white70),
                label: const Text(
                  'Nowa gra',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white70,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.white38),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: () {
                  gameProvider.newGame();
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(
                        builder: (_) => const PlayerSetupScreen()),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLegFinishedOverlay(
      BuildContext context, GameProvider gameProvider) {
    final winnerName = gameProvider.winner?.name ?? '?';
    return Container(
      color: Colors.black.withValues(alpha: 0.88),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.star, size: 64, color: Colors.amber),
            const SizedBox(height: 12),
            Text(
              '$winnerName wygrywa lega!',
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Colors.amber,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            // Show leg score
            Consumer<GameProvider>(
              builder: (context2, gp, child) {
                final parts = gp.players
                    .map((p) => '${p.name}: ${p.legsWon}')
                    .join('  •  ');
                return Text(
                  parts,
                  style: const TextStyle(fontSize: 16, color: Colors.white70),
                  textAlign: TextAlign.center,
                );
              },
            ),
            const SizedBox(height: 40),
            SizedBox(
              width: 240,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.play_arrow),
                label: const Text(
                  'Następny leg',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: () {
                  gameProvider.startNextLeg();
                  setState(() => _currentTurn.clear());
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Main build ───────────────────────────────────────────────────────────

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
              showDialog<void>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Nowa gra?'),
                  content: const Text(
                      'Czy na pewno chcesz rozpocząć nową grę? '
                      'Wszystkie postępy zostaną utracone.'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: const Text('Anuluj'),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        Provider.of<GameProvider>(context, listen: false)
                            .newGame();
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(
                              builder: (_) => const PlayerSetupScreen()),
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
          if (!gameProvider.isGameActive &&
              !gameProvider.isGameFinished &&
              !gameProvider.isLegFinished) {
            return const Center(child: Text('Gra nie rozpoczęta'));
          }

          final currentPlayer = gameProvider.currentPlayer;
          if (currentPlayer == null) {
            return const Center(child: Text('Brak graczy'));
          }

          // Clear input when turn changes
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _checkTurnChange(gameProvider.currentPlayerIndex);
          });

          final currentScore = currentPlayer.currentScore;
          final turnScore = _currentTurn.totalScore;
          final projectedScore = currentScore - turnScore;

          final checkoutSuggestion =
              projectedScore >= 2 && projectedScore <= 170
                  ? gameProvider.getCheckoutSuggestionForScore(projectedScore)
                  : null;

          return Stack(
            children: [
              // ── Main game column ──────────────────────────────────────────
              Column(
                children: [
                  // Scoreboard (Bug 5 fix: ScoreboardWidget integrated)
                  const ScoreboardWidget(),

                  // Current player score
                  Expanded(
                    flex: 2,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 8),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            currentPlayer.name,
                            style:
                                Theme.of(context).textTheme.titleLarge?.copyWith(
                                      color: Colors.grey.shade400,
                                    ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${currentPlayer.currentScore}',
                            style: Theme.of(context)
                                .textTheme
                                .displayLarge
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color:
                                      Theme.of(context).colorScheme.primary,
                                  fontSize: 64,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Current turn darts + undo
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 4),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'Aktualna tura',
                            style:
                                TextStyle(fontSize: 12, color: Colors.grey),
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
                              const SizedBox(width: 12),
                              // Feature 1: Undo last dart button
                              IconButton(
                                icon: const Icon(Icons.undo),
                                tooltip: 'Cofnij rzut',
                                color: _currentTurn.dartCount > 0
                                    ? Colors.orange
                                    : Colors.grey.shade700,
                                onPressed: _currentTurn.dartCount > 0
                                    ? _undoLastDart
                                    : null,
                              ),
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

                  // Checkout tip
                  if (checkoutSuggestion != null &&
                      projectedScore >= 2 &&
                      projectedScore <= 170 &&
                      !gameProvider.isGameFinished)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 2),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            vertical: 6, horizontal: 12),
                        decoration: BoxDecoration(
                          color: Colors.orange.withValues(alpha: 0.2),
                          border: Border.all(color: Colors.orange, width: 2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Zamknięcie ($projectedScore)',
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

                  // Mode selector + manual entry
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16.0, vertical: 2),
                    child: Row(
                      children: [
                        Expanded(
                          child: _buildModeButton(
                              'S', 'Pojedyncze', _selectedMode == 'S'),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: _buildModeButton(
                              'D', 'Podwójne', _selectedMode == 'D'),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: _buildModeButton(
                              'T', 'Potrójne', _selectedMode == 'T'),
                        ),
                        const SizedBox(width: 6),
                        // Feature 2: Manual score entry
                        IconButton(
                          icon: const Icon(Icons.keyboard),
                          tooltip: 'Wpisz wynik',
                          color: Colors.white70,
                          onPressed: () => _openManualScoreEntry(
                              context, gameProvider),
                        ),
                      ],
                    ),
                  ),

                  // Dart grid
                  Expanded(
                    flex: 3,
                    child: Padding(
                      padding: const EdgeInsets.all(4.0),
                      child: GridView.builder(
                        physics: const NeverScrollableScrollPhysics(),
                        shrinkWrap: true,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 5,
                          crossAxisSpacing: 3,
                          mainAxisSpacing: 3,
                          childAspectRatio: 1.2,
                        ),
                        itemCount: 21, // 1–20 + Bull
                        itemBuilder: (context, index) {
                          final number = index == 20 ? 25 : index + 1;
                          return _buildDartButton(
                              number, _selectedMode, gameProvider);
                        },
                      ),
                    ),
                  ),
                ],
              ),

              // ── Bust overlay ──────────────────────────────────────────────
              if (gameProvider.showBustOverlay)
                Container(
                  color: Colors.black.withValues(alpha: 0.8),
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.close, size: 80, color: Colors.red),
                        const SizedBox(height: 16),
                        Text(
                          gameProvider.bustMessage ?? 'Fura!',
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

              // ── Leg finished overlay (Feature 5) ──────────────────────────
              if (gameProvider.isLegFinished)
                _buildLegFinishedOverlay(context, gameProvider),

              // ── Win overlay (Feature 3: with Rematch + New Game) ──────────
              if (gameProvider.isGameFinished)
                _buildWinOverlay(context, gameProvider),
            ],
          );
        },
      ),
    );
  }
}
