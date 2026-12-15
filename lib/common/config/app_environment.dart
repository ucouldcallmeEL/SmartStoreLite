class AppEnvironment {
  static const name = String.fromEnvironment('APP_ENV', defaultValue: 'dev');

  static const baseUrl = String.fromEnvironment(
    'BASE_URL',
    defaultValue: 'https://world.openfoodfacts.org/api/v2/',
  );

  static const connectTimeoutMs = int.fromEnvironment(
    'DIO_CONNECT_TIMEOUT_MS',
    defaultValue: 10000,
  );

  static const receiveTimeoutMs = int.fromEnvironment(
    'DIO_RECEIVE_TIMEOUT_MS',
    defaultValue: 10000,
  );

  static const defaultHeaders = <String, String>{'Accept': 'application/json'};

  static const userAgent = String.fromEnvironment(
    'USER_AGENT',
    defaultValue: 'SmartStoreLite/1.0',
  );

  static bool get isDevelopment => name == 'dev';
}
