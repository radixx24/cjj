import 'package:dio/dio.dart';

import '../storage/secure_token_storage.dart';
import 'api_endpoints.dart';

/// Interceptor de Dio que:
///
/// 1. Inyecta el header `Authorization: Bearer <access_token>` en cada
///    request saliente (excepto en login y refresh).
/// 2. Cuando una respuesta vuelve con HTTP 401, intenta UN refresh con el
///    `refresh_token` almacenado. Si tiene éxito:
///       - actualiza el access_token en `SecureTokenStorage`
///       - rehace la request original con el nuevo header
///       - resuelve la respuesta como si nada hubiera pasado.
///    Si el refresh falla, propaga el error 401 y limpia tokens, lo que
///    fuerza al AuthGate a redirigir a /login.
/// 3. Serializa los refresh: si llegan varios 401 en paralelo, solo se
///    dispara una llamada a `/auth/refresh/`; el resto espera el mismo
///    futuro y reutiliza el access_token resultante.
///
/// Nota: usa un [Dio] separado (`_refreshDio`) para llamar a `/auth/refresh/`
/// y así evitar recursión infinita con el mismo interceptor.
class AuthInterceptor extends QueuedInterceptorsWrapper {
  AuthInterceptor({
    required SecureTokenStorage storage,
    required Dio refreshDio,
    required void Function() onSessionExpired,
  })  : _storage = storage,
        _refreshDio = refreshDio,
        _onSessionExpired = onSessionExpired;

  final SecureTokenStorage _storage;
  final Dio _refreshDio;
  final void Function() _onSessionExpired;

  Future<String?>? _ongoingRefresh;

  static bool _isAuthEndpoint(String path) {
    return path.endsWith(ApiEndpoints.login) ||
        path.endsWith(ApiEndpoints.refresh);
  }

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) {
    if (!_isAuthEndpoint(options.path)) {
      final token = _storage.accessToken;
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    final response = err.response;
    final request = err.requestOptions;

    // Solo intentamos refresh ante 401 en endpoints protegidos y si
    // tenemos refresh_token. Cualquier otro caso se propaga tal cual.
    final shouldTryRefresh = response?.statusCode == 401 &&
        !_isAuthEndpoint(request.path) &&
        (_storage.refreshToken?.isNotEmpty ?? false) &&
        request.extra['__retried__'] != true;

    if (!shouldTryRefresh) {
      return handler.next(err);
    }

    try {
      final newAccess = await _refreshAccessToken();
      if (newAccess == null) {
        await _storage.clear();
        _onSessionExpired();
        return handler.next(err);
      }

      // Reintento idempotente de la request original con el nuevo token.
      request.headers['Authorization'] = 'Bearer $newAccess';
      request.extra['__retried__'] = true;

      final retried = await _refreshDio.fetch(request);
      return handler.resolve(retried);
    } on DioException catch (e) {
      await _storage.clear();
      _onSessionExpired();
      return handler.next(e);
    } catch (_) {
      await _storage.clear();
      _onSessionExpired();
      return handler.next(err);
    }
  }

  /// Garantiza que un único refresh esté en curso a la vez.
  Future<String?> _refreshAccessToken() {
    final inFlight = _ongoingRefresh;
    if (inFlight != null) return inFlight;

    final future = _doRefresh();
    _ongoingRefresh = future;
    future.whenComplete(() => _ongoingRefresh = null);
    return future;
  }

  Future<String?> _doRefresh() async {
    final refresh = _storage.refreshToken;
    if (refresh == null || refresh.isEmpty) return null;

    final response = await _refreshDio.post<Map<String, dynamic>>(
      ApiEndpoints.refresh,
      data: {'refresh': refresh},
    );
    final data = response.data;
    if (data == null) return null;

    final newAccess = data['access'] as String?;
    final newRefresh = data['refresh'] as String?;
    if (newAccess == null || newAccess.isEmpty) return null;

    if (newRefresh != null && newRefresh.isNotEmpty) {
      await _storage.saveTokens(
        accessToken: newAccess,
        refreshToken: newRefresh,
      );
    } else {
      await _storage.updateAccessToken(newAccess);
    }
    return newAccess;
  }
}
