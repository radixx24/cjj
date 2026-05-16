/// Configuración global de la aplicación.
///
/// La URL base de la API se inyecta en tiempo de compilación con
/// `--dart-define=API_BASE_URL=https://mi-backend/api`. De este modo no se
/// requiere modificar código para apuntar a entornos distintos (dev, staging,
/// producción) y se evita exponer URLs sensibles en el repositorio.
class AppConfig {
  AppConfig._();

  /// URL base del backend DRF. Debe terminar SIN slash final.
  ///
  /// Valor por defecto: emulador Android apuntando a localhost del host.
  /// En dispositivos físicos cambie a la IP real o use un túnel TLS.
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000/api',
  );

  /// Timeout de conexión y respuesta para Dio (en segundos).
  static const int connectTimeoutSeconds = 15;
  static const int receiveTimeoutSeconds = 20;

  /// Activa logs detallados de HTTP en consola.
  static const bool enableHttpLogging = bool.fromEnvironment(
    'HTTP_LOGGING',
    defaultValue: true,
  );
}
