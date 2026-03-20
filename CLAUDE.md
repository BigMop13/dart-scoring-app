# CLAUDE.md — Dart Scoring App

## Project Overview
A Flutter dart scoring app for 301/501 games. Written in Dart/Flutter using the `provider` package for state management. The UI is dark-themed and in **Polish** (keep all UI text in Polish).

## Tech Stack
- **Flutter** 3.41.5 (stable), Dart SDK ^3.10.4
- **Provider** ^6.1.1 for state management
- **Target platform**: Android (primary), built with `flutter run -d emulator-5554`

## Environment Setup
```bash
export PATH="/opt/homebrew/opt/openjdk/bin:$PATH"
export JAVA_HOME="/opt/homebrew/opt/openjdk"
export ANDROID_SDK_ROOT="/opt/homebrew/share/android-commandlinetools"
export PATH="$ANDROID_SDK_ROOT/platform-tools:$ANDROID_SDK_ROOT/emulator:$PATH"
```

## Running the App
```bash
# Start emulator (if not already running)
$ANDROID_SDK_ROOT/emulator/emulator -avd Pixel_7_API_36 -no-snapshot -no-audio &

# Run app
cd /Users/kamilclaw/.openclaw/workspace/dart-scoring-app
flutter run -d emulator-5554

# Build APK
flutter build apk --debug
```

## Project Structure
```
lib/
├── main.dart                    # App entry, MaterialApp, dark theme setup
├── models/
│   ├── game.dart                # Game class, GameStatus enum, turn logic
│   ├── player.dart              # Player stats tracking (averages, checkouts, 180s etc.)
│   └── statistics.dart          # Statistics formatting helpers
├── providers/
│   └── game_provider.dart       # ChangeNotifier: game state, bust logic, turn management
├── screens/
│   ├── player_setup_screen.dart # Player name input, 301/501 selection, start game
│   ├── game_screen.dart         # Main game UI: dart input grid, bust overlay, checkout tips
│   ├── scoreboard_widget.dart   # Horizontal scrolling player scoreboard
│   ├── stats_panel.dart         # Inline stats panel (shown during game)
│   └── stats_screen.dart        # Full stats screen (navigate from game)
└── utils/
    └── dart_math.dart           # Checkout map (2-170), bust detection, DartMath utilities
```

## Known Bugs to Fix
1. **Bust logic edge case** — `isBust()` returns true when `newScore == 0` (score of exactly 0 after non-double = bust, but code currently also catches valid doubles; the `submitScore` method relies on the caller to check `isCheckout` first, which doesn't always happen correctly).
2. **Checkout detection** — When player scores exactly 0 but the last dart is NOT a double, it's treated as a bust correctly in `_submitTurn()` in `game_screen.dart`, but `submitScore()` in the provider sets `GameStatus.finished` only when `isCheckout: true` — verify this path is consistent end-to-end.
3. **Auto-advance after bust** — The `Future.delayed(1500ms)` in `game_provider.dart` calls `nextTurn()` after bust overlay, but if the widget is disposed (e.g., user navigates away), this can throw. Add a mounted/lifecycle guard.
4. **Stats not updating on bust turns** — `player.updateStats(score)` is never called when a bust occurs — consider whether to track busted turns or not (document decision either way).
5. **`scoreboard_widget.dart` not used in `game_screen.dart`** — it's imported but `ScoreboardWidget` is never placed in the widget tree. Either integrate it or remove the dead import.
6. **`_DartInput` class defined inside `game_screen.dart`** — should be extracted to its own file or models/ for cleanliness.
7. **Score mode T (Triple) shows T25** — there's no T25 in real darts; disable the T button when number is 25 (Bull).
8. **`ColorScheme.dark()` with deprecated `background` field** — Flutter 3.x deprecates `background`/`onBackground`; migrate to `surface`/`onSurface`.
9. **`stats_screen.dart` / `stats_panel.dart`** — verify these actually render data correctly; stats may show 0.00 for active games because `updateStats` is only called on non-bust turns.

## Missing Features to Implement
1. **Undo last dart** — players need to be able to undo the last dart input in a turn (before submitting). Add an undo button next to the dart display row.
2. **Manual score override** — add a numeric keypad option to type in a total turn score directly (for faster input), as an alternative to the per-dart buttons.
3. **Win screen with options** — the current win overlay has no buttons; add "Rematch" (same players, reset scores) and "New Game" (go back to setup screen) buttons.
4. **Turn history** — track a list of recent turns per player (last 5 scores), display below each player card in the scoreboard.
5. **Legs/Sets support** — currently only single-game; add support for best-of legs (e.g., first to 3 legs wins).
6. **Sound effects** — optional: add a bust sound, checkout sound, and 180 sound using `audioplayers` package.
7. **Landscape layout** — the current layout is portrait-only; consider a side-by-side layout in landscape for 2-player games.
8. **Persistent stats** — use `shared_preferences` or `hive` to persist historical game stats between sessions.

## Code Style
- All UI strings in **Polish**
- Use `const` constructors where possible
- Keep widgets small and extracted — avoid >200-line build() methods
- Use `Theme.of(context)` for colors, not hardcoded hex values
- Use `Provider.of<GameProvider>(context, listen: false)` for action calls, `Consumer<GameProvider>` for reactive UI
- Prefer `StatelessWidget` + Provider over `StatefulWidget` + local state unless truly local (e.g., text input controllers)

## Testing
```bash
flutter test
flutter analyze
```
Run `flutter analyze` before committing — fix all warnings, not just errors.
