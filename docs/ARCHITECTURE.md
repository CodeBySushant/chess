# Kingside — Architecture

Working name: **Kingside** (original brand; Chess.com is a functional benchmark only).

## Monorepo

```
apps/api      NestJS 11 + TypeScript — REST, Socket.IO (S06), BullMQ (S09)
apps/mobile   Flutter — Riverpod, GoRouter, Dio
infra/nginx   Reverse proxy (REST + WebSocket upgrade, rate limit)
docs/         Architecture & decisions
```

## Backend

| Concern | Choice | Why |
|---|---|---|
| Config | `@nestjs/config` + Joi schema | Boot fails on bad/missing env; secrets required in production |
| DB | PostgreSQL 16 via TypeORM 0.3 | Migrations only (`synchronize: false`), run on boot; `schema_migrations` table |
| Cache / realtime coordination | Redis via ioredis (global `REDIS` provider) | Clocks, matchmaking queues, Socket.IO adapter |
| Logging | nestjs-pino (JSON) | Auth headers and cookies redacted |
| Health | `/api/v1/health/live`, `/api/v1/health/ready` | Readiness pings DB + Redis; used by Docker and the app |
| Chess rules | `chess.js` 1.x (BSD-2) wrapped in `ChessGame` | Proven legality; wrapper adds 75-move/fivefold and draw policy |

All routes are under `/api/v1`.

### Chess rules (server-authoritative)

`src/chess/chess-game.ts` is the only place move legality is decided. Clients send UCI moves; the server
validates, applies and broadcasts. Games are rebuilt from the stored UCI list (`ChessGame.fromMoves`).

**Decision — draw policy.** Online play uses `automatic`: threefold repetition and the 50-move rule end the
game immediately, the usual convention on online platforms. `claimable` follows FIDE over-the-board rules: those two can be claimed, and fivefold
repetition and the 75-move rule end the game. Both are tested.

## Mobile

- `lib/core/config/env.dart`: build-time config via `--dart-define` (no secrets in the app).
- `lib/core/network/api_client.dart`: single Dio provider.
- `lib/core/router/app_router.dart`: GoRouter provider; auth redirect + 5-tab shell arrive in S02–S03.
- Feature-first folders under `lib/features/<feature>/`.
- Dependencies are added only in the section that first uses them (Freezed, Socket.IO, Firebase, Drift…).
- Android platform folders are generated with `flutter create --platforms=android .` (see CI).

### Offline play (mobile)

- `lib/chess/chess_position.dart` is the single adapter over `package:chess`. Nothing else imports that package, except the engine, which needs raw move objects for speed.
- `lib/chess/engine/search.dart` is the built-in engine: iterative-deepening negamax with alpha-beta, MVV-LVA ordering, optional quiescence, and simplified PST evaluation. It runs through `Isolate.run`, so the UI never blocks. Levels (in `engine_level.dart`) control depth, root noise, blunder rate and a time limit.
- `features/game/game_controller.dart` is a Riverpod `AutoDisposeNotifier`. Each game screen injects its `GameConfig` through a nested `ProviderScope`. A generation counter drops stale engine replies after a take-back, restart or leaving the screen.
- `features/board/chess_board.dart` handles input and rendering only, with no rules: CustomPaint squares, SVG pieces, tap and drag gestures, one semantics node per square.

## Running locally

```bash
docker compose up -d postgres redis
cd apps/api && cp .env.example .env && npm ci && npm run start:dev
cd apps/mobile && flutter create --org com.kingside --platforms=android . && flutter pub get \
  && flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/api/v1
```
