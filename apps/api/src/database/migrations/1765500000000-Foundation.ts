import { MigrationInterface, QueryRunner } from 'typeorm';

/**
 * Foundation: extensions every later module relies on.
 * Domain tables (users, games, ratings…) arrive in their own section migrations.
 */
export class Foundation1765500000000 implements MigrationInterface {
  name = 'Foundation1765500000000';

  public async up(q: QueryRunner): Promise<void> {
    await q.query(`CREATE EXTENSION IF NOT EXISTS "pgcrypto"`); // gen_random_uuid()
    await q.query(`CREATE EXTENSION IF NOT EXISTS "citext"`); // case-insensitive usernames/emails
  }

  public async down(q: QueryRunner): Promise<void> {
    await q.query(`DROP EXTENSION IF EXISTS "citext"`);
    await q.query(`DROP EXTENSION IF EXISTS "pgcrypto"`);
  }
}
