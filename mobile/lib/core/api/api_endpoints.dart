/// Definición centralizada de todas las rutas relativas que la app consume
/// del backend DRF.
///
/// Reglas:
/// - Ninguna pantalla ni repository debe escribir paths como strings sueltos.
///   Toda URL pasa por aquí. Esto facilita renombrar endpoints o reapuntar
///   versiones de la API en un solo lugar.
/// - Los métodos con parámetros generan la ruta concreta; las rutas estáticas
///   se exponen como constantes.
/// - La base ya está configurada en `Dio.options.baseUrl`. Estos paths NO
///   incluyen host ni `/api`.
class ApiEndpoints {
  ApiEndpoints._();

  // ---- Autenticación ----
  static const String login = '/auth/login/';
  static const String refresh = '/auth/refresh/';
  static const String me = '/auth/me/';

  // ---- Expedientes ----
  static const String caseFiles = '/case-files/';
  static String caseFile(int id) => '/case-files/$id/';

  // ---- Miembros de un expediente ----
  static String members(int caseFileId) => '/case-files/$caseFileId/members/';
  static String member(int caseFileId, int memberId) =>
      '/case-files/$caseFileId/members/$memberId/';

  // ---- Notificaciones ----
  static String caseFileNotifications(int caseFileId) =>
      '/case-files/$caseFileId/notifications/';
  static const String notifications = '/notifications/';
  static String notification(int id) => '/notifications/$id/';
}
