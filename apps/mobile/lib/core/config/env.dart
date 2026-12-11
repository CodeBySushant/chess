/// Build-time configuration via `--dart-define`. No secrets live in the app.
///
/// flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/api/v1
class Env {
  const Env._();

  /// 10.0.2.2 is the Android emulator's alias for the host machine.
  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:3000/api/v1',
  );

  static const environment = String.fromEnvironment('APP_ENV', defaultValue: 'development');

  static bool get isProduction => environment == 'production';
}
