import { INestApplication } from '@nestjs/common';
import { Test } from '@nestjs/testing';
import request from 'supertest';
import { DataSource } from 'typeorm';
import { AppModule } from '../src/app.module';
import { configureApp } from '../src/bootstrap';

/** Requires a real Postgres + Redis (DATABASE_URL / REDIS_URL). */
describe('Health (e2e)', () => {
  let app: INestApplication;

  beforeAll(async () => {
    const moduleRef = await Test.createTestingModule({ imports: [AppModule] }).compile();
    app = configureApp(moduleRef.createNestApplication({ logger: false }));
    await app.init();
  });

  afterAll(async () => {
    await app?.close();
  });

  it('GET /api/v1/health/live -> ok', async () => {
    await request(app.getHttpServer())
      .get('/api/v1/health/live')
      .expect(200)
      .expect({ status: 'ok' });
  });

  it('GET /api/v1/health/ready -> database and redis up', async () => {
    const res = await request(app.getHttpServer()).get('/api/v1/health/ready').expect(200);
    expect(res.body.status).toBe('ok');
    expect(res.body.info.database.status).toBe('up');
    expect(res.body.info.redis.status).toBe('up');
  });

  it('applies the foundation migration (pgcrypto + citext present)', async () => {
    const ds = app.get(DataSource);
    const rows: { extname: string }[] = await ds.query(
      `SELECT extname FROM pg_extension WHERE extname IN ('pgcrypto','citext')`,
    );
    expect(rows.map((r) => r.extname).sort()).toEqual(['citext', 'pgcrypto']);
  });
});
