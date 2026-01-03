class Player {
  final String id;
  final String name;
  int currentScore;
  final int startingScore;
  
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
  
  // Track turn number for first 9 darts (first 3 turns)
  int turnNumber = 0;
  
  Player({
    required this.id,
    required this.name,
    required this.startingScore,
  }) : currentScore = startingScore;
  
  void reset() {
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
  }
  
  void updateStats(int score) {
    // Update total statistics
    totalDarts += 3;
    totalPoints += score;
    
    // Track first 9 darts (first 3 turns)
    if (turnNumber < 3) {
      first9Darts += 3;
      first9Points += score;
    }
    
    // Track high scores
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
  
  // Points Per Dart (PPD)
  double getPPD() {
    return getThreeDartAverage();
  }
  
  // Marks Per Round (MPR) - for 501, MPR = PPD / 3
  double getMPR() {
    return getThreeDartAverage() / 3;
  }
}

