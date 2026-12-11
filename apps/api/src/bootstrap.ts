import { INestApplication } from '@nestjs/common';

/** App-wide settings, shared by main.ts and e2e tests so tests exercise the real config. */
export function configureApp(app: INestApplication): INestApplication {
  app.setGlobalPrefix('api/v1');
  app.enableShutdownHooks();
  return app;
}
