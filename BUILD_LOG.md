# BUILD_LOG

## 2026-12-12 — Session 1

### Environment
- Node 22, npm 10, PostgreSQL 16 and Redis 7 available locally. Docker CLI present, but no daemon was running.
- Blocked: pub.dev and storage.googleapis.com (Flutter SDK and pub packages).

### Section 00 — Foundation
**Created:** `apps/api/{package.json,tsconfig*.json,nest-cli.json,eslint.config.mjs,.prettierrc,.env.example,Dockerfile,.dockerignore}`,
`src/{main,app.module,bootstrap}.ts`, `src/config/env.validation.ts`, `src/database/{typeorm.options,data-source,database.module}.ts`,
`src/database/migrations/1765500000000-Foundation.ts`, `src/redis/redis.module.ts`, `src/health/*`, `test/health.e2e-spec.ts`;
`docker-compose.yml`, `infra/nginx/nginx.conf`, `.github/workflows/ci.yml`, `docs/ARCHITECTURE.md`;
`apps/mobile/{pubspec.yaml,analysis_options.yaml,lib/**,test/backend_health_test.dart}`.

**Dependencies (API):** @nestjs/{common,core,platform-express,config,typeorm,terminus} 11, typeorm 0.3, pg, ioredis, joi,
nestjs-pino/pino-http, chess.js 1.4 (BSD-2-Clause). All are MIT/BSD/Apache licensed.
**Dependencies (mobile):** flutter_riverpod, go_router, dio. More are added only when a section first needs them.

**Decisions**
- TypeORM rather than Prisma: Prisma downloads engine binaries at install time, which is fragile in locked-down CI and sandboxes.
- Migrations run on boot, with `synchronize` off.
- No codegen (Freezed or riverpod_generator) yet, because there was no way to run build_runner.
- CI generates Android platform folders with `flutter create` so the generated code isn't committed.

**Issues**
- An ESLint 10 and @eslint/js peer conflict: pinned ESLint 9.
- The `@nestjs/schematics` package was missing for `nest build`, so it was added as a dev dependency.

**Tests:** e2e 3/3 (live, ready, migration extensions).

### Section 04 (backend half) — Chess rules
**Created:** `src/chess/chess-game.ts`, `src/chess/chess-game.spec.ts`.
**Decision:** a configurable draw policy (`automatic` / `claimable`); see ARCHITECTURE.md.
**Issue:** one test expectation was wrong (`a8=Q` actually gives check, so the SAN is `a8=Q+`). The test position was fixed, not the engine.
**Tests:** 19/19. They cover legality, pins, castling (including through check), en passant (including expiry), promotion and
under-promotion, checkmate, stalemate, insufficient material, threefold, 50-move, fivefold, 75-move, clock reset, replay and PGN.
