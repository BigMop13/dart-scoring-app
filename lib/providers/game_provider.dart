import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/player.dart';
import '../models/game.dart';
import '../utils/dart_math.dart';

class GameProvider extends ChangeNotifier {
  Game? _game;
  String? _bustMessage;
  bool _showBustOverlay = false;
  bool _disposed = false;

  // Persistent historical stats (totals across all sessions)
  Map<String, dynamic> _historicalStats = {};

  Game? get game => _game;
  String? get bustMessage => _bustMessage;
  bool get showBustOverlay => _showBustOverlay;

  List<Player> get players => _game?.players ?? [];
  Player? get currentPlayer => _game?.getCurrentPlayer();
  int get currentPlayerIndex => _game?.currentPlayerIndex ?? 0;
  bool get isGameActive => _game?.status == GameStatus.playing;
  bool get isGameFinished => _game?.status == GameStatus.finished;
  bool get isLegFinished => _game?.status == GameStatus.legFinished;

  /// The winner player when the match is over.
  Player? get winner {
    if (_game == null) return null;
    return _game!.players.firstWhere(
      (p) => p.legsWon >= _game!.legsToWin,
      orElse: () => _game!.players.first,
    );
  }

  GameProvider() {
    _loadHistoricalStats();
  }

  // ─── Persistent stats ────────────────────────────────────────────────────

  Future<void> _loadHistoricalStats() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('historical_stats');
      if (raw != null) {
        _historicalStats =
            Map<String, dynamic>.from(jsonDecode(raw) as Map);
      }
    } catch (_) {
      // Silently ignore persistence errors
    }
  }

  Future<void> _saveHistoricalStats() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('historical_stats', jsonEncode(_historicalStats));
    } catch (_) {}
  }

  void _accumulateStats(Player player) {
    final key = player.name;
    final existing = Map<String, dynamic>.from(
      (_historicalStats[key] as Map?)?.cast<String, dynamic>() ?? {},
    );
    existing['gamesPlayed'] = ((existing['gamesPlayed'] as int?) ?? 0) + 1;
    existing['totalDarts'] =
        ((existing['totalDarts'] as int?) ?? 0) + player.totalDarts;
    existing['totalPoints'] =
        ((existing['totalPoints'] as int?) ?? 0) + player.totalPoints;
    existing['scores180'] =
        ((existing['scores180'] as int?) ?? 0) + player.scores180;
    _historicalStats[key] = existing;
    _saveHistoricalStats();
  }

  Map<String, dynamic> getHistoricalStatsForPlayer(String name) {
    return Map<String, dynamic>.from(
      (_historicalStats[name] as Map?)?.cast<String, dynamic>() ?? {},
    );
  }

  // ─── Setup ───────────────────────────────────────────────────────────────

  void addPlayer(String name, int startingScore) {
    _game ??= Game(players: []);
    final player = Player(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      startingScore: startingScore,
    );
    _game!.players.add(player);
    notifyListeners();
  }

  void removePlayer(String playerId) {
    if (_game == null) return;
    _game!.players.removeWhere((p) => p.id == playerId);
    if (_game!.currentPlayerIndex >= _game!.players.length) {
      _game!.currentPlayerIndex = 0;
    }
    notifyListeners();
  }

  void startGame({int legsToWin = 1}) {
    if (_game == null || _game!.players.isEmpty) return;
    _game = Game(
      players: _game!.players,
      legsToWin: legsToWin,
    );
    _game!.startGame();
    notifyListeners();
  }

  // ─── Scoring ─────────────────────────────────────────────────────────────

  /// Submit a turn's score.
  ///
  /// [score] is the total points for the turn.
  /// [isCheckout] must be true when the last dart was a double that brought
  /// the score to exactly zero.
  ///
  /// Bust conditions handled here:
  ///   - DartMath.isBust() → score < 0 or score == 1
  ///   - score == 0 but isCheckout == false → last dart was not a double
  ///
  /// Design decision: bust turns are NOT added to player statistics.
  void submitScore(int score, {bool isCheckout = false}) {
    if (_game == null || !isGameActive) return;
    final player = currentPlayer;
    if (player == null) return;

    _bustMessage = null;
    _showBustOverlay = false;

    final newScore = player.currentScore - score;

    // ── Bust detection ──────────────────────────────────────────────────
    // DartMath.isBust returns true for newScore < 0 or newScore == 1.
    // We also treat newScore == 0 without a proper double as a bust.
    final bool isBust = DartMath.isBust(player.currentScore, score) ||
        (newScore == 0 && !isCheckout);

    if (isBust) {
      _bustMessage = 'Fura!';
      _showBustOverlay = true;
      notifyListeners();

      // Auto-advance after bust overlay; guard against disposal.
      Future.delayed(const Duration(milliseconds: 1500), () {
        if (_disposed) return;
        if (_game != null && _game!.status == GameStatus.playing) {
          _showBustOverlay = false;
          nextTurn();
        }
      });
      return;
    }

    // ── Apply score ──────────────────────────────────────────────────────
    final previousScore = player.currentScore;
    player.currentScore = newScore;

    // ── Checkout ─────────────────────────────────────────────────────────
    if (player.currentScore == 0 && isCheckout) {
      player.checkoutSuccesses++;
      player.updateStats(score);
      _accumulateStats(player);
      player.legsWon++;

      if (_game!.isMatchOver()) {
        _game!.status = GameStatus.finished;
      } else {
        _game!.status = GameStatus.legFinished;
      }
      notifyListeners();
      return;
    }

    // ── Checkout attempt tracking ─────────────────────────────────────────
    // Increment attempt if player was in checkout range at start of turn.
    if (previousScore <= 170 && previousScore >= 2) {
      player.checkoutAttempts++;
    }

    // ── Normal turn stats ─────────────────────────────────────────────────
    player.updateStats(score);
    notifyListeners();
  }

  void autoAdvanceTurn() {
    if (_game == null || isGameFinished) return;
    nextTurn();
  }

  void nextTurn() {
    if (_game == null) return;
    _game!.nextTurn();
    _bustMessage = null;
    _showBustOverlay = false;
    notifyListeners();
  }

  // ─── Leg / Match management ───────────────────────────────────────────────

  /// Called when current leg is over but match continues (isLegFinished).
  void startNextLeg() {
    if (_game == null) return;
    _game!.startNextLeg();
    _bustMessage = null;
    _showBustOverlay = false;
    notifyListeners();
  }

  void resetGame() {
    if (_game == null) return;
    _game!.resetGame();
    _bustMessage = null;
    _showBustOverlay = false;
    notifyListeners();
  }

  void newGame() {
    _game = null;
    _bustMessage = null;
    _showBustOverlay = false;
    notifyListeners();
  }

  // ─── Checkout suggestions ────────────────────────────────────────────────

  CheckoutSuggestion? getCheckoutSuggestion() {
    final player = currentPlayer;
    if (player == null) return null;
    return DartMath.getCheckoutSuggestion(player.currentScore);
  }

  CheckoutSuggestion? getCheckoutSuggestionForScore(int score) {
    return DartMath.getCheckoutSuggestion(score);
  }

  // ─── Bust overlay helpers ────────────────────────────────────────────────

  void clearBustMessage() {
    _bustMessage = null;
    _showBustOverlay = false;
    notifyListeners();
  }

  void hideBustOverlay() {
    _showBustOverlay = false;
    notifyListeners();
  }

  // ─── Lifecycle ───────────────────────────────────────────────────────────

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
