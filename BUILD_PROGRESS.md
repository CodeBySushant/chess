# BUILD_PROGRESS

_Last updated: 2026-12-12 (session 6)_

## Direction
The user decided to **build offline features first and do the backend last** (session 2). The backend code from session 1 stays in place, unused.

## Current section
Offline track. S01/S04/S05 core **verified on the user's phone (Samsung SM A266B)**: analyze clean, 19/19 tests after fix2.
Session 3 (clocks, sounds, settings, resume) verified: 31/31 tests, running on device, pushed to GitHub.
Session 4 (tabs, history, stats, review) verified: 46/46 tests, on device, pushed.
Session 5 (puzzles) verified: 58/58 tests, on device, pushed with 2,641 puzzles.
Session 6 polish: new wooden sound set, smoother board animation, premoves, SVG precache, app icon and splash (**not yet compiled**).

## Completed
- none fully.

## In progress
| Section | Done | Remaining |
|---|---|---|
| 00 Foundation | API foundation (tested), Flutter scaffold | First `flutter analyze/test/build` on the user's machine |
| 01 Design system | Tokens, light/dark themes, 3 board themes, themed Material components | Component showcase, more shared widgets |
| 04 Board & rules | Server engine (tested); Flutter adapter, board widget, promotion, move list, PGN; **clocks with increment, flag/timeout, low-time warning** | Premoves |
| 05 Computer chess | Engine (5 levels, isolate, clock-aware time budget), vs computer + pass & play, take back (untimed only), resign, rematch, **save/resume unfinished game** | Stockfish decision |
| 03 Home & navigation (offline) | Five-tab shell (StatefulShellRoute), Home with greeting, record, Continue card, quick actions and recent games; Learn/Compete show honest coming-soon states | Notifications, daily puzzle entry, backend data |
| 07 Profiles (offline) | Local stats: W/L/D, streaks, by colour and engine level; game history with filters, swipe-to-delete and undo | Ratings (Glicko-2), server sync |
| 09 Analysis (offline) | Review with the built-in engine: per-move eval, best/good/inaccuracy/mistake/blunder, accuracy %, eval graph, best-move arrow, results cached on the record | Stockfish server analysis, AI coach |
| 08 Learning (puzzles) | Bundled Lichess puzzles (16 seed, ~2,760 after `tools/puzzles` build), daily puzzle and streak, rated puzzles (Elo-style, K 40→20), Puzzle Rush (3 min, 3 strikes, rising difficulty), hints, solution playback, any-mate acceptance | Lessons, opening/endgame trainers, Puzzle Battle (online) |
| 12 Settings (offline part) | Theme mode, board theme, coordinates, legal hints, sound, vibration (persisted); licences page with piece credit | Profile/privacy/account (backend) |

## Pending
02, 03, 06–13 (backend-dependent work is deferred to the end).

## Known issues / blockers
1. **Flutter not compiled in the sandbox**, because pub.dev and the Flutter SDK can't be reached from it. Code is hand-reviewed only. The user runs analyze/test/build locally and reports the errors.
2. **Docker not run in the sandbox.**
3. **Stockfish license decision (product owner).** Stockfish is GPL-3.0, so embedding it in the app makes the app's distributed code GPL. The options: (a) embed it and open-source the app, (b) run Stockfish only on the server (analysis, Section 09), (c) keep the built-in engine for offline play. (c) is what's in place now.
4. Piece art is cburnett (CC BY-SA 3.0) and needs an in-app credit. Original pieces are still to be designed.

## Test results
- API: 19 unit + 3 e2e pass (session 1).
- Mobile: tests written (`chess_position_test`, `engine_test`, `game_screen_test`, `backend_health_test`); **not yet run**.

## Resume here
1. Get the user's `flutter analyze` / `flutter test` output for session 3 and fix any errors.
2. Remaining polish: opening and endgame trainers, original piece art. Then the backend (Section 02 auth) or Play Store prep.
