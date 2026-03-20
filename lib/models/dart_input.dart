/// Represents a single dart throw with its display notation and numeric value.
class DartScore {
  final String notation; // e.g. "T20", "D19", "S5", "BULL"
  final int value;

  const DartScore({required this.notation, required this.value});

  @override
  String toString() => notation;

  bool get isDouble => notation.startsWith('D') || notation == 'BULL';
}

/// Tracks the up to 3 darts thrown in a single turn.
class DartInput {
  DartScore? dart1;
  DartScore? dart2;
  DartScore? dart3;

  int get totalScore =>
      (dart1?.value ?? 0) + (dart2?.value ?? 0) + (dart3?.value ?? 0);

  bool get isComplete => dart1 != null && dart2 != null && dart3 != null;

  int get dartCount {
    int count = 0;
    if (dart1 != null) count++;
    if (dart2 != null) count++;
    if (dart3 != null) count++;
    return count;
  }

  DartScore? get lastDart => dart3 ?? dart2 ?? dart1;

  void addDart(DartScore dart) {
    if (dart1 == null) {
      dart1 = dart;
      return;
    }
    if (dart2 == null) {
      dart2 = dart;
      return;
    }
    dart3 ??= dart;
  }

  /// Removes the most recently added dart (undo last dart).
  bool undoLast() {
    if (dart3 != null) {
      dart3 = null;
      return true;
    } else if (dart2 != null) {
      dart2 = null;
      return true;
    } else if (dart1 != null) {
      dart1 = null;
      return true;
    }
    return false;
  }

  void clear() {
    dart1 = null;
    dart2 = null;
    dart3 = null;
  }
}
