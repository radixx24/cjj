import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/errors/api_exception.dart';
import '../../../core/storage/secure_token_storage.dart';
import '../data/auth_repository.dart';
import '../models/auth_user.dart';

/// Estados posibles de la sesión.
enum AuthStatus {
  unknown,        // aún no se cargó el storage
  unauthenticated,
  authenticating, // login en curso
  authenticated,
  expired,        // refresh falló; debe re-loguearse
}

/// Estado inmutable expuesto a las pantallas y al router.
@immutable
class AuthState {
  const AuthState({
    required this.status,
    this.user,
    this.errorMessage,
  });

  final AuthStatus status;
  final AuthUser? user;
  final String? errorMessage;

  const AuthState.unknown() : this(status: AuthStatus.unknown);

  AuthState copyWith({
    AuthStatus? status,
    AuthUser? user,
    String? errorMessage,
    bool clearError = false,
    bool clearUser = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: clearUser ? null : (user ?? this.user),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// Controller que gestiona el ciclo de vida de la sesión.
///
/// Usado por: LoginScreen (para disparar login), AuthGate / router (para
/// decidir hacia dónde navegar), ProfileScreen (para mostrar usuario y
/// para cerrar sesión) y por el listener de sesión expirada del ApiClient.
class AuthController extends StateNotifier<AuthState> {
  AuthController({
    required SecureTokenStorage storage,
    required AuthRepository repository,
  })  : _storage = storage,
        _repository = repository,
        super(const AuthState.unknown());

  final SecureTokenStorage _storage;
  final AuthRepository _repository;

  /// Carga inicial: lee tokens del storage seguro y, si existen, intenta
  /// obtener el usuario actual. Si /auth/me/ falla con 401, el interceptor
  /// ya habrá intentado un refresh; si igualmente falla, queda expirada.
  Future<void> bootstrap() async {
    if (!_storage.isLoaded) {
      await _storage.load();
    }
    if (!_storage.hasSession) {
      state = const AuthState(status: AuthStatus.unauthenticated);
      return;
    }
    try {
      final user = await _repository.fetchCurrentUser();
      state = AuthState(status: AuthStatus.authenticated, user: user);
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        await _storage.clear();
        state = const AuthState(status: AuthStatus.expired);
      } else {
        // Sin red u otro error: mantenemos tokens y dejamos al usuario
        // entrar como autenticado parcial. Las pantallas mostrarán error
        // hasta que recupere conexión.
        state = AuthState(
          status: AuthStatus.authenticated,
          errorMessage: e.message,
        );
      }
    }
  }

  Future<void> login({
    required String username,
    required String password,
  }) async {
    state = state.copyWith(
      status: AuthStatus.authenticating,
      clearError: true,
    );
    try {
      final tokens = await _repository.login(
        username: username,
        password: password,
      );
      await _storage.saveTokens(
        accessToken: tokens.access,
        refreshToken: tokens.refresh,
      );
      final user = await _repository.fetchCurrentUser();
      state = AuthState(status: AuthStatus.authenticated, user: user);
    } on ApiException catch (e) {
      state = AuthState(
        status: AuthStatus.unauthenticated,
        errorMessage: e.message,
      );
    }
  }

  Future<void> logout() async {
    await _storage.clear();
    state = const AuthState(status: AuthStatus.unauthenticated);
  }

  /// Invocado por el [ApiClient] cuando el refresh falla.
  Future<void> markSessionExpired() async {
    await _storage.clear();
    state = const AuthState(status: AuthStatus.expired);
  }
}

/// Provider principal del controller. Se suscribe al "tick" de sesión
/// expirada emitido por el [ApiClient] para limpiar el estado.
final authControllerProvider =
    StateNotifierProvider<AuthController, AuthState>((ref) {
  final controller = AuthController(
    storage: ref.watch(secureTokenStorageProvider),
    repository: ref.watch(authRepositoryProvider),
  );
  ref.listen<int>(sessionExpiredSignalProvider, (previous, next) {
    if (previous != null && next > previous) {
      controller.markSessionExpired();
    }
  });
  return controller;
});
