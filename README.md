# Kingside

A chess platform: Flutter Android app plus a NestJS backend.

- Architecture: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)
- Progress: [BUILD_PROGRESS.md](BUILD_PROGRESS.md) · [IMPLEMENTATION_STATUS.md](IMPLEMENTATION_STATUS.md) · [BUILD_LOG.md](BUILD_LOG.md)

```bash
docker compose up -d postgres redis
cd apps/api && cp .env.example .env && npm ci && npm test && npm run start:dev
```
