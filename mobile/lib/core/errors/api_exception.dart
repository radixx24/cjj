import 'package:dio/dio.dart';

/// Excepción de dominio que abstrae los errores de Dio para que la capa de
/// UI no tenga que conocer detalles HTTP. Toda llamada HTTP que falle debe
/// terminar lanzando un [ApiException] (no un [DioException]).
class ApiException implements Exception {
  ApiException({
    required this.message,
    this.statusCode,
    this.payload,
    this.kind = ApiErrorKind.unknown,
  });

  /// Mensaje legible para el usuario final. Las pantallas pueden mostrarlo
  /// directamente en un `SnackBar` o en un `ErrorView`.
  final String message;

  /// Código HTTP cuando aplica (puede ser null en errores de red).
  final int? statusCode;

  /// Cuerpo crudo de la respuesta (útil para debug o para extraer detalles
  /// específicos de validación del backend).
  final dynamic payload;

  final ApiErrorKind kind;

  bool get isUnauthorized => statusCode == 401;
  bool get isForbidden => statusCode == 403;
  bool get isNotFound => statusCode == 404;
  bool get isValidation => statusCode == 400 || statusCode == 422;

  /// Convierte un [DioException] en un [ApiException] con un mensaje
  /// localizado y categorizado.
  factory ApiException.fromDio(DioException error) {
    final response = error.response;
    final status = response?.statusCode;
    final data = response?.data;

    // Conexión / timeouts
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return ApiException(
          message: 'Tiempo de espera agotado. Revise su conexión.',
          kind: ApiErrorKind.timeout,
        );
      case DioExceptionType.connectionError:
        return ApiException(
          message: 'No se pudo conectar al servidor.',
          kind: ApiErrorKind.network,
        );
      case DioExceptionType.cancel:
        return ApiException(
          message: 'Solicitud cancelada.',
          kind: ApiErrorKind.cancelled,
        );
      case DioExceptionType.badCertificate:
        return ApiException(
          message: 'Certificado del servidor no es válido.',
          kind: ApiErrorKind.network,
        );
      case DioExceptionType.badResponse:
      case DioExceptionType.unknown:
        break;
    }

    return ApiException(
      message: _extractMessage(data, status),
      statusCode: status,
      payload: data,
      kind: _kindFromStatus(status),
    );
  }

  /// Intenta extraer un mensaje legible del payload de error DRF, que suele
  /// venir como:
  ///   {"detail": "..."} o {"field": ["err1", "err2"], ...}
  static String _extractMessage(dynamic data, int? status) {
    if (data is Map) {
      final detail = data['detail'];
      if (detail is String && detail.isNotEmpty) {
        return detail;
      }
      // Errores de validación campo a campo.
      final entries = <String>[];
      data.forEach((key, value) {
        if (value is List) {
          entries.add('$key: ${value.join(', ')}');
        } else if (value is String) {
          entries.add('$key: $value');
        }
      });
      if (entries.isNotEmpty) return entries.join('\n');
    }
    if (data is String && data.isNotEmpty) return data;

    switch (status) {
      case 400:
        return 'Solicitud inválida.';
      case 401:
        return 'Sesión expirada o credenciales inválidas.';
      case 403:
        return 'No tiene permisos para esta acción.';
      case 404:
        return 'Recurso no encontrado.';
      case 500:
        return 'Error interno del servidor.';
      default:
        return 'Ocurrió un error inesperado.';
    }
  }

  static ApiErrorKind _kindFromStatus(int? status) {
    if (status == null) return ApiErrorKind.unknown;
    if (status == 401) return ApiErrorKind.unauthorized;
    if (status == 403) return ApiErrorKind.forbidden;
    if (status == 404) return ApiErrorKind.notFound;
    if (status >= 400 && status < 500) return ApiErrorKind.validation;
    if (status >= 500) return ApiErrorKind.server;
    return ApiErrorKind.unknown;
  }

  @override
  String toString() => 'ApiException($statusCode): $message';
}

enum ApiErrorKind {
  network,
  timeout,
  unauthorized,
  forbidden,
  notFound,
  validation,
  server,
  cancelled,
  unknown,
}
