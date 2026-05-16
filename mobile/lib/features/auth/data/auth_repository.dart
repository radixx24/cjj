import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_endpoints.dart';
import '../models/auth_user.dart';
import '../models/token_pair.dart';

/// Repository de autenticación.
///
/// Endpoints consumidos:
/// - POST /api/auth/login/    → [login]
/// - POST /api/auth/refresh/  → manejado por el interceptor, no aquí
/// - GET  /api/auth/me/       → [fetchCurrentUser]
class AuthRepository {
  AuthRepository(this._api);

  final ApiClient _api;

  Future<TokenPair> login({
    required String username,
    required String password,
  }) async {
    final response = await _api.post<Map<String, dynamic>>(
      ApiEndpoints.login,
      body: {
        'username': username,
        'password': password,
      },
    );
    return TokenPair.fromJson(response.data ?? const {});
  }

  Future<AuthUser> fetchCurrentUser() async {
    final response = await _api.get<Map<String, dynamic>>(ApiEndpoints.me);
    return AuthUser.fromJson(response.data ?? const {});
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.watch(apiClientProvider));
});
