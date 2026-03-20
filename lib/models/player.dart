class Player {
  final String id;
  final String name;
  int currentScore;
  final int startingScore;

  // Legs won in the current match
  int legsWon = 0;

  // Statistics tracking
  int totalDarts = 0;
  int totalPoints = 0;
  int first9Darts = 0;
  int first9Points = 0;
  int checkoutAttempts = 0;
  int checkoutSuccesses = 0;
  int scores60Plus = 0;
  int scores100Plus = 0;
  int scores140Plus = 0;
  int scores180 = 0;

  // Track turn number for first-9-darts average (first 3 turns)
  int turnNumber = 0;

  // Recent turn scores (last 5 turns), newest first.
  // Bust turns are NOT recorded here (design decision: only count scoring turns).
  final List<int> recentTurns = [];
  static const int maxRecentTurns = 5;

  Player({
    required this.id,
    required this.name,
    required this.startingScore,
  }) : currentScore = startingScore;

  /// Resets per-leg state (score, turn stats). Call at the start of each leg.
  void resetLeg() {
    currentScore = startingScore;
    totalDarts = 0;
    totalPoints = 0;
    first9Darts = 0;
    first9Points = 0;
    checkoutAttempts = 0;
    checkoutSuccesses = 0;
    scores60Plus = 0;
    scores100Plus = 0;
    scores140Plus = 0;
    scores180 = 0;
    turnNumber = 0;
    recentTurns.clear();
  }

  /// Full reset including legs won (use for a brand-new match).
  void reset() {
    resetLeg();
    legsWon = 0;
  }

  /// Call after every non-bust turn to record score and update stats.
  void updateStats(int score) {
    totalDarts += 3;
    totalPoints += score;

    // First-9-darts average (first 3 turns = 9 darts)
    if (turnNumber < 3) {
      first9Darts += 3;
      first9Points += score;
    }

    // High-score buckets
    if (score >= 180) {
      scores180++;
    } else if (score >= 140) {
      scores140Plus++;
    } else if (score >= 100) {
      scores100Plus++;
    } else if (score >= 60) {
      scores60Plus++;
    }

    turnNumber++;

    // Keep last N turns (newest first)
    recentTurns.insert(0, score);
    if (recentTurns.length > maxRecentTurns) {
      recentTurns.removeLast();
    }
  }

  double getThreeDartAverage() {
    if (totalDarts == 0) return 0.0;
    return totalPoints / totalDarts;
  }

  double getFirst9Average() {
    if (first9Darts == 0) return 0.0;
    return first9Points / first9Darts;
  }

  double getCheckoutPercentage() {
    if (checkoutAttempts == 0) return 0.0;
    return (checkoutSuccesses / checkoutAttempts) * 100;
  }

  /// Points Per Dart
  double getPPD() => getThreeDartAverage();

  /// Marks Per Round
  double getMPR() => getThreeDartAverage() / 3;
}
