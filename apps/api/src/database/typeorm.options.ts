import { join } from 'path';
import { DataSourceOptions } from 'typeorm';

/** Shared by the Nest module and the TypeORM CLI so both see identical settings. */
export function buildTypeOrmOptions(databaseUrl: string): DataSourceOptions {
  return {
    type: 'postgres',
    url: databaseUrl,
    entities: [join(__dirname, '..', '**', '*.entity.{ts,js}')],
    migrations: [join(__dirname, 'migrations', '*.{ts,js}')],
    migrationsTableName: 'schema_migrations',
    synchronize: false, // schema changes only via migrations
    logging: false,
  };
}
