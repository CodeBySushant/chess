# BUILD_PROGRESS

_Last updated: 2026-12-12 (session 3)_

## Direction
The user decided to **build offline features first and do the backend last** (session 2). The backend code from session 1 stays in place, unused.

## Current section
Offline track. S01/S04/S05 core **verified on the user's phone (Samsung SM A266B)**: analyze clean, 19/19 tests after fix2.
Session 3 added clocks, sounds, settings and resume (**not yet compiled**).

## Completed
- none fully.

## In progress
| Section | Done | Remaining |
|---|---|---|
| 00 Foundation | API foundation (tested), Flutter scaffold | First `flutter analyze/test/build` on the user's machine |
| 01 Design system | Tokens, light/dark themes, 3 board themes, themed Material components | Component showcase, more shared widgets |
| 04 Board & rules | Server engine (tested); Flutter adapter, board widget, promotion, move list, PGN; **clocks with increment, flag/timeout, low-time warning** | Premoves |
| 05 Computer chess | Engine (5 levels, isolate, clock-aware time budget), vs computer + pass & play, take back (untimed only), resign, rematch, **save/resume unfinished game** | Stockfish decision |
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
2. Next offline candidates: game history list (finished games stored locally), local game review with the built-in engine, puzzles from a bundled set, five-tab navigation shell.
