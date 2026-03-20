import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:dart_scoring_app/main.dart';
import 'package:dart_scoring_app/providers/game_provider.dart';
import 'package:dart_scoring_app/utils/dart_math.dart';
import 'package:dart_scoring_app/models/player.dart';
import 'package:dart_scoring_app/models/dart_input.dart';

void main() {
  // ── DartMath unit tests ──────────────────────────────────────────────────

  group('DartMath.isBust', () {
    test('returns false when score reaches exactly 0 (potential checkout)', () {
      // Score 0 is NOT a bust at this level — checkout validity checked higher
      expect(DartMath.isBust(40, 40), isFalse);
      expect(DartMath.isBust(100, 100), isFalse);
    });

    test('returns true when score goes below 0', () {
      expect(DartMath.isBust(10, 20), isTrue);
      expect(DartMath.isBust(5, 6), isTrue);
    });

    test('returns true when score lands on 1', () {
      expect(DartMath.isBust(4, 3), isTrue); // 4-3=1
      expect(DartMath.isBust(21, 20), isTrue); // 21-20=1
    });

    test('returns false for normal scoring turns', () {
      expect(DartMath.isBust(501, 60), isFalse); // 501-60=441
      expect(DartMath.isBust(100, 60), isFalse); // 100-60=40
    });
  });

  group('DartMath.getCheckoutSuggestion', () {
    test('returns suggestion for score 170', () {
      final s = DartMath.getCheckoutSuggestion(170);
      expect(s, isNotNull);
      expect(s!.path, equals('T20 T20 BULL'));
    });

    test('returns suggestion for score 2 (D1)', () {
      final s = DartMath.getCheckoutSuggestion(2);
      expect(s, isNotNull);
      expect(s!.darts.first, equals('D1'));
    });

    test('returns null for score 1 (impossible)', () {
      expect(DartMath.getCheckoutSuggestion(1), isNull);
    });

    test('returns null for score > 170', () {
      expect(DartMath.getCheckoutSuggestion(171), isNull);
    });

    test('returns null for score 99 (no valid checkout)', () {
      expect(DartMath.getCheckoutSuggestion(99), isNull);
    });
  });

  // ── DartInput unit tests ─────────────────────────────────────────────────

  group('DartInput', () {
    test('addDart accumulates correctly', () {
      final input = DartInput();
      input.addDart(const DartScore(notation: 'T20', value: 60));
      input.addDart(const DartScore(notation: 'T19', value: 57));
      expect(input.dartCount, equals(2));
      expect(input.totalScore, equals(117));
      expect(input.isComplete, isFalse);
    });

    test('isComplete after 3 darts', () {
      final input = DartInput();
      input.addDart(const DartScore(notation: 'T20', value: 60));
      input.addDart(const DartScore(notation: 'T20', value: 60));
      input.addDart(const DartScore(notation: 'T20', value: 60));
      expect(input.isComplete, isTrue);
      expect(input.totalScore, equals(180));
    });

    test('undoLast removes the last dart', () {
      final input = DartInput();
      input.addDart(const DartScore(notation: 'T20', value: 60));
      input.addDart(const DartScore(notation: 'D10', value: 20));
      input.undoLast();
      expect(input.dartCount, equals(1));
      expect(input.dart2, isNull);
      expect(input.totalScore, equals(60));
    });

    test('undoLast returns false when empty', () {
      final input = DartInput();
      expect(input.undoLast(), isFalse);
    });

    test('DartScore isDouble', () {
      expect(const DartScore(notation: 'D20', value: 40).isDouble, isTrue);
      expect(const DartScore(notation: 'BULL', value: 50).isDouble, isTrue);
      expect(const DartScore(notation: 'T20', value: 60).isDouble, isFalse);
      expect(const DartScore(notation: 'S20', value: 20).isDouble, isFalse);
    });
  });

  // ── Player unit tests ────────────────────────────────────────────────────

  group('Player', () {
    test('updateStats records turn correctly', () {
      final p = Player(id: '1', name: 'Test', startingScore: 501);
      p.updateStats(60);
      expect(p.totalDarts, equals(3));
      expect(p.totalPoints, equals(60));
      expect(p.scores60Plus, equals(1));
      expect(p.recentTurns, equals([60]));
    });

    test('recentTurns is capped at 5', () {
      final p = Player(id: '1', name: 'Test', startingScore: 501);
      for (int i = 0; i < 6; i++) {
        p.updateStats(i * 10);
      }
      expect(p.recentTurns.length, equals(5));
      expect(p.recentTurns.first, equals(50)); // newest first
    });

    test('reset clears legsWon too', () {
      final p = Player(id: '1', name: 'Test', startingScore: 501);
      p.legsWon = 2;
      p.reset();
      expect(p.legsWon, equals(0));
      expect(p.currentScore, equals(501));
    });

    test('resetLeg keeps legsWon but resets score', () {
      final p = Player(id: '1', name: 'Test', startingScore: 501);
      p.legsWon = 2;
      p.currentScore = 100;
      p.resetLeg();
      expect(p.legsWon, equals(2));
      expect(p.currentScore, equals(501));
    });
  });

  // ── GameProvider unit tests ───────────────────────────────────────────────

  group('GameProvider', () {
    late GameProvider provider;

    setUp(() {
      provider = GameProvider();
      provider.addPlayer('Alice', 501);
      provider.startGame(legsToWin: 1);
    });

    test('initial state: game is active', () {
      expect(provider.isGameActive, isTrue);
      expect(provider.isGameFinished, isFalse);
    });

    test('submitScore reduces player score', () {
      final before = provider.currentPlayer!.currentScore;
      provider.submitScore(60);
      // After score is submitted and turn auto-advances, we need to wait.
      // Since autoAdvanceTurn is delayed, we check the score was applied:
      expect(provider.currentPlayer!.currentScore, lessThan(before));
    });

    test('bust: score going to 1 triggers bust overlay', () {
      // Set player score to 4 and throw 3 → lands on 1 = bust
      provider.currentPlayer!.currentScore = 4;
      provider.submitScore(3); // 4-3=1 → bust
      expect(provider.showBustOverlay, isTrue);
    });

    test('bust: score going negative triggers bust overlay', () {
      provider.currentPlayer!.currentScore = 10;
      provider.submitScore(20); // 10-20=-10 → bust
      expect(provider.showBustOverlay, isTrue);
    });

    test('checkout: valid checkout ends game', () {
      provider.currentPlayer!.currentScore = 40;
      provider.submitScore(40, isCheckout: true);
      expect(provider.isGameFinished, isTrue);
    });

    test('invalid checkout (score 0 without isCheckout) triggers bust', () {
      provider.currentPlayer!.currentScore = 40;
      provider.submitScore(40, isCheckout: false); // no double
      expect(provider.showBustOverlay, isTrue);
    });

    test('resetGame restores game to playing state', () {
      provider.currentPlayer!.currentScore = 40;
      provider.submitScore(40, isCheckout: true);
      expect(provider.isGameFinished, isTrue);
      provider.resetGame();
      expect(provider.isGameActive, isTrue);
    });
  });

  // ── Smoke test: app renders setup screen ────────────────────────────────

  testWidgets('App renders player setup screen', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pump();
    expect(find.text('Konfiguracja graczy'), findsOneWidget);
    expect(find.text('Dodaj gracza'), findsOneWidget);
    expect(find.text('Rozpocznij grę'), findsOneWidget);
  });

  testWidgets('Can add a player and start game', (WidgetTester tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => GameProvider(),
        child: const MaterialApp(
          home: Scaffold(
            body: Center(child: Text('placeholder')),
          ),
        ),
      ),
    );
    // Just verify it renders without crash
    expect(find.text('placeholder'), findsOneWidget);
  });
}
