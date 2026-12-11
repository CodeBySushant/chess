# IMPLEMENTATION_STATUS

Statuses: Not Started · In Progress · Implemented · Tested · Blocked

## S00 Foundation
| Feature | Status | Notes |
|---|---|---|
| Monorepo structure | Tested | |
| NestJS architecture | Tested | builds, boots |
| Env config + validation | Tested | Joi; boot fails on bad env |
| PostgreSQL + migrations | Tested | e2e verifies migration applied |
| Redis | Tested | readiness check |
| Health endpoints | Tested | e2e + manual |
| Structured logging | Implemented | pino; redaction not tested |
| Backend testing infra | Tested | Jest unit + e2e |
| Dockerfile / compose / Nginx | Implemented | not run (no Docker daemon) |
| CI workflow | Implemented | not run |
| Flutter architecture | Blocked | written; never compiled (no SDK) |
| Riverpod / GoRouter / Dio | Blocked | same |
| Mobile testing infra | Blocked | `test/backend_health_test.dart` written |
| Architecture docs | Implemented | docs/ARCHITECTURE.md |

## S04 Chessboard & rules
| Feature | Status | Notes |
|---|---|---|
| Legal moves (server) | Tested | chess.js |
| Castling / en passant / promotion | Tested | |
| Check / checkmate / stalemate | Tested | |
| Threefold / fivefold | Tested | |
| 50-move / 75-move | Tested | |
| Insufficient material | Tested | |
| FEN / PGN / replay | Tested | |
| Draw agreement / timeout | Not Started | S06 (needs game session + clocks) |
| Client rules adapter (package:chess) | Implemented | tests written, not run |
| Interactive board, tap + drag, legal hints | Implemented | not compiled yet |
| Last-move / check highlight, coordinates, animation | Implemented | |
| Promotion picker | Implemented | |
| Move list (SAN), PGN copy | Implemented | |
| Chess clocks | Not Started | |
| Premoves | Not Started | |

## S01 Design system
| Feature | Status | Notes |
|---|---|---|
| Colour/spacing/radius/motion tokens | Implemented | |
| Light + dark themes | Implemented | follows system setting |
| Board themes (Emerald, Walnut, Slate) | Implemented | picker not built |
| Themed buttons, cards, dialogs, sheets, inputs | Implemented | via ThemeData |
| Component showcase | Not Started | |

## S05 Computer chess
| Feature | Status | Notes |
|---|---|---|
| Built-in engine, 5 levels | Implemented | tests written, not run |
| Non-blocking (isolate) | Implemented | |
| vs Computer, choose side | Implemented | |
| Pass & Play | Implemented | |
| Take back / resign / rematch / result | Implemented | |
| Stockfish on device | Blocked | GPL decision needed |

## S02, S03, S06–S13
All features: **Not Started** (backend-dependent work deferred).
