# BUILD_PROGRESS

_Last updated: 2026-12-12 (session 1)_

## Current section
**SECTION 00**: backend done and verified; mobile half **Blocked** (Flutter toolchain unavailable).
**SECTION 04**: backend rules engine done and tested; Flutter board not started.

## Completed
- none fully. S00 stays open until the Flutter app builds.

## In progress
| Section | Done | Remaining |
|---|---|---|
| 00 Foundation | Monorepo, NestJS app, env validation, Postgres + migrations, Redis, health checks, logging, Dockerfile, compose, Nginx, CI, architecture doc, Flutter scaffold (Riverpod, GoRouter, Dio, diagnostics screen) | `flutter pub get` / analyze / test / build; `docker compose up` run |
| 04 Chess rules | Server `ChessGame` (legality, special moves, all draw rules, PGN, replay) with 19 tests | Flutter board, clocks, notation UI |

## Pending
01, 02, 03, 05, 06, 07, 08, 09, 10, 11, 12, 13

## Known issues / blockers
1. **Flutter blocked**: the build sandbox could not reach `pub.dev` or `storage.googleapis.com`, so no Flutter SDK or pub packages. The Dart code is written but **has never been compiled**. Unblock by allowing those hosts, or by running on a machine with Flutter.
2. **Docker not run**: there was no Docker daemon in the sandbox. The compose file, Dockerfile and Nginx config are written but have not been executed.

## Test results (session 1)
- API unit: 19/19 pass (`npm test`)
- API e2e: 3/3 pass against real Postgres 16 + Redis 7 (`npm run test:e2e`)
- Prettier, ESLint, `tsc --noEmit`, `nest build`: pass
- Manual: built server booted, `/api/v1/health/ready` returned database up and redis up, migration recorded

## Build results
- API: `nest build` OK; `node dist/main.js` boots
- Mobile: not built (blocked)

## Resume here
1. If Flutter is available: in `apps/mobile`, run `flutter create --org com.kingside --project-name kingside --platforms=android .`, then `flutter pub get`, `flutter analyze`, `flutter test`, `flutter build apk --debug`. Fix any errors, then close S00.
2. Start **S01 Design System** (Flutter). If Flutter is still blocked, continue backend-independent work: **S02 auth API** (users migration, JWT access/refresh, Google ID-token verification, guest accounts).
