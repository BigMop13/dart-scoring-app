class CheckoutSuggestion {
  final String path;
  final List<String> darts;

  const CheckoutSuggestion({
    required this.path,
    required this.darts,
  });
}

class DartMath {
  // Maximum checkout score (170)
  static const int maxCheckout = 170;

  // Common checkout combinations
  // Format: score -> [dart1, dart2, dart3]
  static final Map<int, List<String>?> _checkoutMap = {
    170: ['T20', 'T20', 'BULL'],
    167: ['T20', 'T19', 'BULL'],
    164: ['T20', 'T18', 'BULL'],
    161: ['T20', 'T17', 'BULL'],
    160: ['T20', 'T20', 'D20'],
    158: ['T20', 'T20', 'D19'],
    157: ['T20', 'T19', 'D20'],
    156: ['T20', 'T20', 'D18'],
    155: ['T20', 'T19', 'D19'],
    154: ['T20', 'T18', 'D20'],
    153: ['T20', 'T19', 'D18'],
    152: ['T20', 'T20', 'D16'],
    151: ['T20', 'T17', 'D20'],
    150: ['T20', 'T18', 'D18'],
    149: ['T20', 'T19', 'D16'],
    148: ['T20', 'T20', 'D14'],
    147: ['T20', 'T17', 'D18'],
    146: ['T20', 'T18', 'D16'],
    145: ['T20', 'T19', 'D14'],
    144: ['T20', 'T20', 'D12'],
    143: ['T20', 'T17', 'D16'],
    142: ['T20', 'T18', 'D14'],
    141: ['T20', 'T19', 'D12'],
    140: ['T20', 'T20', 'D10'],
    139: ['T19', 'T14', 'D20'],
    138: ['T20', 'T18', 'D12'],
    137: ['T20', 'T19', 'D10'],
    136: ['T20', 'T20', 'D8'],
    135: ['T20', 'T17', 'D12'],
    134: ['T20', 'T18', 'D10'],
    133: ['T20', 'T19', 'D8'],
    132: ['T20', 'T20', 'D6'],
    131: ['T20', 'T17', 'D10'],
    130: ['T20', 'T18', 'D8'],
    129: ['T19', 'T20', 'D6'],
    128: ['T18', 'T14', 'D16'],
    127: ['T20', 'T17', 'D8'],
    126: ['T19', 'T19', 'D6'],
    125: ['T20', 'T19', 'D4'],
    124: ['T20', 'T16', 'D8'],
    123: ['T19', 'T16', 'D9'],
    122: ['T18', 'T18', 'D7'],
    121: ['T20', 'T17', 'D5'],
    120: ['T20', 'S20', 'D20'],
    119: ['T19', 'T12', 'D13'],
    118: ['T20', 'S18', 'D20'],
    117: ['T20', 'S17', 'D20'],
    116: ['T20', 'S16', 'D20'],
    115: ['T20', 'S15', 'D20'],
    114: ['T20', 'S14', 'D20'],
    113: ['T19', 'S16', 'D20'],
    112: ['T20', 'S12', 'D20'],
    111: ['T20', 'S11', 'D20'],
    110: ['T20', 'S10', 'D20'],
    109: ['T20', 'S9', 'D20'],
    108: ['T20', 'S8', 'D20'],
    107: ['T19', 'S10', 'D20'],
    106: ['T20', 'S6', 'D20'],
    105: ['T20', 'S5', 'D20'],
    104: ['T20', 'S4', 'D20'],
    103: ['T20', 'S3', 'D20'],
    102: ['T20', 'S2', 'D20'],
    101: ['T20', 'S1', 'D20'],
    100: ['T20', 'D20'],
    99: null, // No valid checkout
    98: ['T20', 'D19'],
    97: ['T19', 'D20'],
    96: ['T20', 'D18'],
    95: ['T19', 'D19'],
    94: ['T18', 'D20'],
    93: ['T19', 'D18'],
    92: ['T20', 'D16'],
    91: ['T17', 'D20'],
    90: ['T18', 'D18'],
    89: ['T19', 'D16'],
    88: ['T20', 'D14'],
    87: ['T17', 'D18'],
    86: ['T18', 'D16'],
    85: ['T19', 'D14'],
    84: ['T20', 'D12'],
    83: ['T17', 'D16'],
    82: ['T18', 'D14'],
    81: ['T19', 'D12'],
    80: ['T20', 'D10'],
    79: ['T13', 'D20'],
    78: ['T18', 'D12'],
    77: ['T19', 'D10'],
    76: ['T20', 'D8'],
    75: ['T17', 'D12'],
    74: ['T18', 'D10'],
    73: ['T19', 'D8'],
    72: ['T20', 'D6'],
    71: ['T17', 'D10'],
    70: ['T18', 'D8'],
    69: ['T19', 'D6'],
    68: ['T20', 'D4'],
    67: ['T17', 'D8'],
    66: ['T18', 'D6'],
    65: ['T19', 'D4'],
    64: ['T16', 'D8'],
    63: ['T17', 'D6'],
    62: ['T18', 'D4'],
    61: ['T15', 'D8'],
    60: ['T20'],
    59: ['T19', 'D1'],
    58: ['T18', 'D2'],
    57: ['T19'],
    56: ['T16', 'D4'],
    55: ['T17', 'D2'],
    54: ['T18'],
    53: ['T13', 'D7'],
    52: ['T20'],
    51: ['T17'],
    50: ['BULL'],
    49: ['T15', 'D2'],
    48: ['T16'],
    47: ['T15', 'D1'],
    46: ['T14', 'D2'],
    45: ['T15'],
    44: ['T12', 'D4'],
    43: ['T13', 'D2'],
    42: ['T14'],
    41: ['T13', 'D1'],
    40: ['D20'],
    39: ['T13'],
    38: ['D19'],
    37: ['T11', 'D2'],
    36: ['D18'],
    35: ['T11', 'D1'],
    34: ['D17'],
    33: ['T11'],
    32: ['D16'],
    31: ['T9', 'D2'],
    30: ['D15'],
    29: ['T9', 'D1'],
    28: ['D14'],
    27: ['T9'],
    26: ['D13'],
    25: ['T7', 'D2'],
    24: ['D12'],
    23: ['T7', 'D1'],
    22: ['D11'],
    21: ['T7'],
    20: ['D10'],
    19: ['T5', 'D2'],
    18: ['D9'],
    17: ['T5', 'D1'],
    16: ['D8'],
    15: ['T5'],
    14: ['D7'],
    13: ['T3', 'D2'],
    12: ['D6'],
    11: ['T3', 'D1'],
    10: ['D5'],
    9: ['T3'],
    8: ['D4'],
    7: ['T1', 'D2'],
    6: ['D3'],
    5: ['T1', 'D1'],
    4: ['D2'],
    3: ['T1'],
    2: ['D1'],
  };

  /// Get checkout suggestion for a given score.
  /// Returns null if score is invalid (> 170, < 2, or no valid checkout exists).
  static CheckoutSuggestion? getCheckoutSuggestion(int score) {
    if (score < 2 || score > maxCheckout) return null;
    if (score == 1) return null;

    if (_checkoutMap.containsKey(score)) {
      final darts = _checkoutMap[score];
      if (darts == null) return null;
      return CheckoutSuggestion(path: darts.join(' '), darts: darts);
    }

    return _calculateCheckout(score);
  }

  /// Calculate checkout path for scores not in the predefined map.
  static CheckoutSuggestion? _calculateCheckout(int score) {
    if (score <= 40 && score % 2 == 0) {
      return CheckoutSuggestion(
        path: 'D${score ~/ 2}',
        darts: ['D${score ~/ 2}'],
      );
    }

    if (score <= 100) {
      for (int triple = 20; triple >= 1; triple--) {
        final remaining = score - triple * 3;
        if (remaining > 0 && remaining <= 40 && remaining % 2 == 0) {
          return CheckoutSuggestion(
            path: 'T$triple D${remaining ~/ 2}',
            darts: ['T$triple', 'D${remaining ~/ 2}'],
          );
        }
      }
    }

    for (int t1 = 20; t1 >= 1; t1--) {
      for (int t2 = 20; t2 >= 1; t2--) {
        final remaining = score - t1 * 3 - t2 * 3;
        if (remaining > 0 && remaining <= 40 && remaining % 2 == 0) {
          return CheckoutSuggestion(
            path: 'T$t1 T$t2 D${remaining ~/ 2}',
            darts: ['T$t1', 'T$t2', 'D${remaining ~/ 2}'],
          );
        }
      }
    }

    return null;
  }

  /// Check if a dart score causes a bust.
  ///
  /// A bust occurs when:
  /// - The score goes BELOW zero (overshot)
  /// - The score lands exactly on 1 (cannot finish on a double from 1)
  ///
  /// NOTE: A score of exactly 0 is NOT considered a bust here — it may be a
  /// valid checkout (last dart was a double) or an invalid checkout attempt
  /// (last dart was not a double). That distinction is the caller's
  /// responsibility and is handled in submitScore() / _submitTurn().
  static bool isBust(int currentScore, int dartScore) {
    final newScore = currentScore - dartScore;
    return newScore < 0 || newScore == 1;
  }

  /// Check if score is in valid checkout range (2–170).
  static bool isInCheckoutRange(int score) {
    return score >= 2 && score <= maxCheckout;
  }
}
