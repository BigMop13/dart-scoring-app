import 'player.dart';

class Statistics {
  static String formatAverage(double average) {
    if (average == 0.0) return '0.00';
    return average.toStringAsFixed(2);
  }
  
  static String formatPercentage(double percentage) {
    if (percentage == 0.0) return '0.0%';
    return '${percentage.toStringAsFixed(1)}%';
  }
  
  static String formatPPD(double ppd) {
    return formatAverage(ppd);
  }
  
  static String formatMPR(double mpr) {
    return formatAverage(mpr);
  }
  
  static Map<String, dynamic> getPlayerStats(Player player) {
    return {
      'threeDartAverage': formatAverage(player.getThreeDartAverage()),
      'first9Average': formatAverage(player.getFirst9Average()),
      'checkoutPercentage': formatPercentage(player.getCheckoutPercentage()),
      'ppd': formatPPD(player.getPPD()),
      'mpr': formatMPR(player.getMPR()),
      'scores60Plus': player.scores60Plus,
      'scores100Plus': player.scores100Plus,
      'scores140Plus': player.scores140Plus,
      'scores180': player.scores180,
      'totalDarts': player.totalDarts,
      'checkoutAttempts': player.checkoutAttempts,
      'checkoutSuccesses': player.checkoutSuccesses,
    };
  }
}

