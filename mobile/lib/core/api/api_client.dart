import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_config.dart';
import '../errors/api_exception.dart';
import '../storage/secure_token_storage.dart';
import 'auth_interceptor.dart';

/// Wrapper sobre [Dio] que centraliza:
/// - base URL, timeouts y headers JSON por defecto,
/// - inyección del [AuthInterceptor] (Bearer + refresh automático),
/// - logging HTTP en modo desarrollo,
/// - conversión uniforme de [DioException] a [ApiException].
///
/// Toda la app debe consumir HTTP a través de esta clase. No usar `Dio()`
/// directo en repositories ni pantallas.
class ApiClient {
  ApiClient({
    required Dio dio,
  }) : _dio = dio;

  final Dio _dio;

  /// Acceso de bajo nivel (raro; usar los helpers tipados de abajo).
  Dio get raw => _dio;

  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? query,
    Options? options,
  }) {
    return _wrap(() => _dio.get<T>(
          path,
          queryParameters: query,
          options: options,
        ));
  }

  Future<Response<T>> post<T>(
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    Options? options,
  }) {
    return _wrap(() => _dio.post<T>(
          path,
          data: body,
          queryParameters: query,
          options: options,
        ));
  }

  Future<Response<T>> patch<T>(
    String path, {
    Object? body,
    Options? options,
  }) {
    return _wrap(() => _dio.patch<T>(path, data: body, options: options));
  }

  Future<Response<T>> delete<T>(
    String path, {
    Object? body,
    Options? options,
  }) {
    return _wrap(() => _dio.delete<T>(path, data: body, options: options));
  }

  Future<Response<T>> _wrap<T>(Future<Response<T>> Function() call) async {
    try {
      return await call();
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}

/// Construye y configura el [Dio] base.
Dio _buildBaseDio() {
  final dio = Dio(
    BaseOptions(
      baseUrl: AppConfig.apiBaseUrl,
      connectTimeout: const Duration(seconds: AppConfig.connectTimeoutSeconds),
      receiveTimeout: const Duration(seconds: AppConfig.receiveTimeoutSeconds),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
      // Aceptamos cualquier status para poder mapear errores nosotros y no
      // depender del default (`< 400`).
      validateStatus: (status) => status != null && status < 500,
    ),
  );
  if (AppConfig.enableHttpLogging) {
    dio.interceptors.add(
      LogInterceptor(
        request: true,
        requestHeader: false,
        requestBody: true,
        responseHeader: false,
        responseBody: true,
        error: true,
        logPrint: (obj) {
          // ignore: avoid_print
          print(obj);
        },
      ),
    );
  }
  return dio;
}

/// [Dio] independiente que el [AuthInterceptor] usa para llamar a
/// `/auth/refresh/` sin recursión.
final _refreshDioProvider = Provider<Dio>((ref) {
  return Dio(
    BaseOptions(
      baseUrl: AppConfig.apiBaseUrl,
      connectTimeout: const Duration(seconds: AppConfig.connectTimeoutSeconds),
      receiveTimeout: const Duration(seconds: AppConfig.receiveTimeoutSeconds),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
      validateStatus: (status) => status != null && status < 500,
    ),
  );
});

/// Callback opcional que se ejecuta cuando una sesión expira (refresh
/// falló). El controller de auth se suscribe a este provider y limpia su
/// estado para que el router redirija a /login.
final sessionExpiredSignalProvider =
    StateProvider<int>((ref) => 0); // contador "tick"

/// Provider singleton del [ApiClient]. Una sola instancia en toda la app.
final apiClientProvider = Provider<ApiClient>((ref) {
  final storage = ref.watch(secureTokenStorageProvider);
  final refreshDio = ref.watch(_refreshDioProvider);

  final dio = _buildBaseDio();
  dio.interceptors.add(
    AuthInterceptor(
      storage: storage,
      refreshDio: refreshDio,
      onSessionExpired: () {
        // Incrementar el "tick" notifica al controller de auth, que limpia
        // estado y dispara la redirección a /login vía router.
        ref.read(sessionExpiredSignalProvider.notifier).state += 1;
      },
    ),
  );
  return ApiClient(dio: dio);
});
