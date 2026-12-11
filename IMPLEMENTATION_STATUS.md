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
| Interactive board, drag & drop, highlights | Not Started | Flutter |
| Clocks, notation UI, move history UI | Not Started | Flutter |
| Client-side rules lib (Dart) | Not Started | for offline play / premoves |

## S01–S03, S05–S13
All features: **Not Started**.
