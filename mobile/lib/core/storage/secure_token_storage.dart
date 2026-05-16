import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Almacenamiento seguro de tokens JWT.
///
/// Usa [FlutterSecureStorage], que en Android delega en el Keystore +
/// EncryptedSharedPreferences. NO se debe leer/escribir tokens en
/// `SharedPreferences` planas, archivos locales, ni variables globales.
///
/// Tres responsabilidades:
/// - Persistir `access_token` y `refresh_token` tras un login exitoso.
/// - Exponer lectura síncrona en memoria (caché en RAM) para que el
///   interceptor no haga I/O en cada request.
/// - Borrar tokens en logout o cuando el refresh falla irrecuperablemente.
class SecureTokenStorage {
  SecureTokenStorage({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  static const _kAccess = 'cjj_access_token';
  static const _kRefresh = 'cjj_refresh_token';

  final FlutterSecureStorage _storage;

  String? _cachedAccess;
  String? _cachedRefresh;
  bool _loaded = false;

  /// Carga ambos tokens desde el storage seguro a memoria.
  /// Se llama una sola vez en el arranque (AuthGate / splash).
  Future<void> load() async {
    _cachedAccess = await _storage.read(key: _kAccess);
    _cachedRefresh = await _storage.read(key: _kRefresh);
    _loaded = true;
  }

  bool get isLoaded => _loaded;
  String? get accessToken => _cachedAccess;
  String? get refreshToken => _cachedRefresh;
  bool get hasSession =>
      (_cachedAccess?.isNotEmpty ?? false) &&
      (_cachedRefresh?.isNotEmpty ?? false);

  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    _cachedAccess = accessToken;
    _cachedRefresh = refreshToken;
    await _storage.write(key: _kAccess, value: accessToken);
    await _storage.write(key: _kRefresh, value: refreshToken);
  }

  /// Reemplaza únicamente el `access_token` (caso típico tras un refresh
  /// exitoso). El `refresh_token` puede o no rotarse según configuración
  /// del backend; si se rota, usar [saveTokens].
  Future<void> updateAccessToken(String accessToken) async {
    _cachedAccess = accessToken;
    await _storage.write(key: _kAccess, value: accessToken);
  }

  Future<void> clear() async {
    _cachedAccess = null;
    _cachedRefresh = null;
    await _storage.delete(key: _kAccess);
    await _storage.delete(key: _kRefresh);
  }
}

/// Provider singleton del almacenamiento seguro. Se inyecta en `ApiClient`,
/// `AuthInterceptor` y en los controllers de autenticación.
final secureTokenStorageProvider = Provider<SecureTokenStorage>((ref) {
  return SecureTokenStorage();
});
