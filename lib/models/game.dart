import 'player.dart';

enum GameStatus {
  notStarted,
  playing,
  legFinished, // a leg ended, but match continues
  finished, // match over
}

class Game {
  List<Player> players;
  int currentPlayerIndex;
  GameStatus status;

  /// Number of legs needed to win the match (e.g. 2 = first to 2 legs wins).
  final int legsToWin;

  /// How many legs have been completed so far.
  int legsPlayed;

  Game({
    required this.players,
    this.currentPlayerIndex = 0,
    this.status = GameStatus.notStarted,
    this.legsToWin = 1,
    this.legsPlayed = 0,
  });

  void nextTurn() {
    if (players.isEmpty) return;
    currentPlayerIndex = (currentPlayerIndex + 1) % players.length;
  }

  Player? getCurrentPlayer() {
    if (players.isEmpty) return null;
    return players[currentPlayerIndex];
  }

  bool isMatchOver() {
    return players.any((p) => p.legsWon >= legsToWin);
  }

  /// Start a new leg: reset all players' leg state, keep legs-won count.
  void startNextLeg() {
    legsPlayed++;
    for (final p in players) {
      p.resetLeg();
    }
    // The player who lost the previous leg throws first next leg
    // (simple rule: same player order; you could rotate here if desired)
    status = GameStatus.playing;
  }

  void resetGame() {
    legsPlayed = 0;
    for (final p in players) {
      p.reset();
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
