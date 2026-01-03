import 'package:flutter/foundation.dart';
import '../models/player.dart';
import '../models/game.dart';
import '../utils/dart_math.dart';

class GameProvider extends ChangeNotifier {
  Game? _game;
  String? _bustMessage;
  bool _showBustOverlay = false;
  
  Game? get game => _game;
  String? get bustMessage => _bustMessage;
  bool get showBustOverlay => _showBustOverlay;
  
  List<Player> get players => _game?.players ?? [];
  Player? get currentPlayer => _game?.getCurrentPlayer();
  int get currentPlayerIndex => _game?.currentPlayerIndex ?? 0;
  bool get isGameActive => _game?.status == GameStatus.playing;
  bool get isGameFinished => _game?.status == GameStatus.finished;
  
  // Get checkout suggestion for a specific score (for real-time updates)
  CheckoutSuggestion? getCheckoutSuggestionForScore(int score) {
    return DartMath.getCheckoutSuggestion(score);
  }
  
  void addPlayer(String name, int startingScore) {
    if (_game == null) {
      _game = Game(players: []);
    }
    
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
    
    _game!.players.removeWhere((player) => player.id == playerId);
    
    // Adjust current player index if needed
    if (_game!.currentPlayerIndex >= _game!.players.length) {
      _game!.currentPlayerIndex = 0;
    }
    
    notifyListeners();
  }
  
  void startGame() {
    if (_game == null || _game!.players.isEmpty) return;
    
    _game!.startGame();
    notifyListeners();
  }
  
  void submitScore(int score, {bool isCheckout = false}) {
    if (_game == null || !isGameActive) return;
    
    final player = currentPlayer;
    if (player == null) return;
    
    // Clear previous bust message and overlay
    _bustMessage = null;
    _showBustOverlay = false;
    
    // Check for bust
    if (DartMath.isBust(player.currentScore, score)) {
      _bustMessage = 'Fura!';
      _showBustOverlay = true;
      notifyListeners();
      
      // Show bust overlay briefly, then advance to next turn
      Future.delayed(const Duration(milliseconds: 1500), () {
        if (_game != null && _game!.status == GameStatus.playing) {
          _showBustOverlay = false;
          nextTurn();
        }
      });
      return;
    }
    
    // Store previous score for statistics
    final previousScore = player.currentScore;
    
    // Update player score
    player.currentScore -= score;
    
    // Check if score went to exactly 0 (checkout success)
    if (player.currentScore == 0 && isCheckout) {
      player.checkoutSuccesses++;
      _game!.status = GameStatus.finished;
      notifyListeners();
      return;
    }
    
    // Check if player is in checkout range (score <= 170)
    if (previousScore <= 170 && previousScore >= 2) {
      player.checkoutAttempts++;
    }
    
    // Update statistics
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
  
  CheckoutSuggestion? getCheckoutSuggestion() {
    final player = currentPlayer;
    if (player == null) return null;
    
    return DartMath.getCheckoutSuggestion(player.currentScore);
  }
  
  void resetGame() {
    if (_game == null) return;
    
    _game!.resetGame();
    _bustMessage = null;
    notifyListeners();
  }
  
  void newGame() {
    _game = null;
    _bustMessage = null;
    notifyListeners();
  }
  
  void clearBustMessage() {
    _bustMessage = null;
    _showBustOverlay = false;
    notifyListeners();
  }
  
  void hideBustOverlay() {
    _showBustOverlay = false;
    notifyListeners();
  }
}

