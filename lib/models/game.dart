import 'player.dart';

enum GameStatus {
  notStarted,
  playing,
  finished,
}

class Game {
  List<Player> players;
  int currentPlayerIndex;
  GameStatus status;
  
  Game({
    required this.players,
    this.currentPlayerIndex = 0,
    this.status = GameStatus.notStarted,
  });
  
  void nextTurn() {
    if (players.isEmpty) return;
    
    currentPlayerIndex = (currentPlayerIndex + 1) % players.length;
  }
  
  Player? getCurrentPlayer() {
    if (players.isEmpty) return null;
    return players[currentPlayerIndex];
  }
  
  bool isGameOver() {
    return players.any((player) => player.currentScore == 0);
  }
  
  void resetGame() {
    for (var player in players) {
      player.reset();
    }
    currentPlayerIndex = 0;
    status = GameStatus.playing;
  }
  
  void startGame() {
    if (players.isEmpty) return;
    status = GameStatus.playing;
    currentPlayerIndex = 0;
  }
}

