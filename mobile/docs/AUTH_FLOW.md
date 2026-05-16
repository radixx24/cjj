# Flujo de autenticación JWT

Este documento describe paso a paso cómo la app gestiona el ciclo de vida
de la sesión: login, persistencia, renovación automática, logout y
expiración.

---

## 1. Login

Pantalla: `LoginScreen` (`lib/features/auth/screens/login_screen.dart`).

1. El usuario ingresa `username` y `password`.
2. `LoginScreen` invoca `AuthController.login(...)`.
3. `AuthController` llama `AuthRepository.login(...)` →
   `POST /api/auth/login/`.
4. El backend responde `{ "access": "...", "refresh": "..." }`.
5. El controller guarda ambos tokens con
   `SecureTokenStorage.saveTokens(...)`.
6. El controller llama `AuthRepository.fetchCurrentUser()` →
   `GET /api/auth/me/` para poblar `AuthUser`.
7. `AuthState.status = authenticated` y el router redirige a
   `/case-files`.

Errores:
- Credenciales inválidas → `ApiException` → mensaje bajo el formulario.
- Sin red → mismo mecanismo, mensaje categorizado.

---

## 2. Guardado seguro de tokens

Archivo: `lib/core/storage/secure_token_storage.dart`.

- Backend de almacenamiento:
  - Android: `EncryptedSharedPreferences` + Keystore.
- Claves usadas: `cjj_access_token`, `cjj_refresh_token`.
- Los tokens también se cachean en memoria tras `load()` para que el
  interceptor no haga I/O en cada request.
- `clear()` se llama en logout y en sesión expirada.

**No** existe ningún otro lugar donde se persistan tokens.

---

## 3. Lectura del usuario autenticado

- Al arrancar, `SplashScreen` invoca `AuthController.bootstrap()`.
- Si `SecureTokenStorage.hasSession` es true, se llama
  `GET /api/auth/me/`.
- Si responde 200: usuario logueado, se navega a `/case-files`.
- Si responde 401: el interceptor probará refresh (ver §4). Si también
  falla, el storage se limpia y `AuthState.status = expired`.

---

## 4. Renovación automática del access_token

Archivo: `lib/core/api/auth_interceptor.dart`.

Reglas:

1. **Skip de auth endpoints**: el interceptor nunca añade Bearer a
   `/auth/login/` ni a `/auth/refresh/`, ni intenta refresh sobre ellos.
2. **Inyección de Bearer**: en cualquier otro request añade
   `Authorization: Bearer <access>`.
3. **Detección de 401**: si la respuesta es 401 y aún no se reintentó,
   y hay `refresh_token`, intenta una sola llamada a `/auth/refresh/`.
4. **Cliente de refresh dedicado** (`_refreshDio`): un `Dio` separado sin
   el interceptor, para evitar recursión si el propio refresh devolviera
   un 401.
5. **Serialización del refresh**: si llegan múltiples 401 simultáneos
   (varias requests en paralelo), solo uno dispara `_doRefresh()`; el
   resto espera el mismo `Future` (`_ongoingRefresh`).
6. **Reintento idempotente**: con el nuevo `access_token`, el interceptor
   marca la request original con `extra['__retried__'] = true` y la
   reenvía con `_refreshDio.fetch(request)`. La pantalla recibe la
   respuesta como si nada hubiera pasado.
7. **Rotación de refresh**: si la respuesta del refresh incluye un nuevo
   `refresh_token`, se guarda; si no, solo se actualiza `access_token`.

---

## 5. Logout

Pantalla: `ProfileScreen` → botón "Cerrar sesión".

- Llama `AuthController.logout()`.
- Limpia tokens (`SecureTokenStorage.clear()`).
- `AuthState.status = unauthenticated`.
- El `routerProvider` reacciona y empuja a `/login`.

---

## 6. Sesión expirada

Cuando el refresh automático falla (refresh_token vencido o revocado):

1. El interceptor llama `_storage.clear()`.
2. El interceptor invoca el callback `onSessionExpired`, que
   incrementa `sessionExpiredSignalProvider`.
3. `AuthController` lo escucha y ejecuta `markSessionExpired()`, que
   limpia tokens (defensivo) y pasa a `AuthStatus.expired`.
4. El router empuja a `/login` y la pantalla muestra:
   _"Su sesión expiró. Inicie sesión nuevamente."_

---

## 7. Qué pasa si el refresh_token falla

- **401 desde /auth/refresh/**: refresh_token inválido → limpiar tokens,
  estado `expired`, redirigir a `/login`.
- **Sin red durante el refresh**: se propaga el error como `ApiException`;
  la app NO limpia tokens automáticamente para no perder la sesión por
  un corte de conexión temporal. La pantalla mostrará un `ErrorView` con
  reintento.
- **Sin refresh_token en storage**: no se intenta refresh; el 401 se
  propaga tal cual, lo que dispara el flujo de sesión expirada.

---

## 8. Diagrama textual del flujo

```
[Arranque]
    └── SplashScreen.bootstrap()
            ├── SecureTokenStorage.load()
            │     ├── sin tokens → status=unauthenticated → /login
            │     └── con tokens → GET /auth/me/
            │            ├── 200 → status=authenticated → /case-files
            │            ├── 401 → interceptor.refresh()
            │            │           ├── ok → reintenta /me/ → 200 → /case-files
            │            │           └── fail → status=expired → /login
            │            └── error de red → status=authenticated con warning
            
[Login]
    └── POST /auth/login/
            ├── 200 → saveTokens → GET /auth/me/ → /case-files
            └── error → errorMessage en pantalla

[Petición protegida cualquiera]
    └── add Bearer
            ├── 200 → respuesta a la pantalla
            ├── 401 → interceptor.refresh()
            │           ├── ok → re-emite request original → 200 → pantalla
            │           └── fail → clear tokens → /login
            ├── otro error → ApiException → ErrorView

[Logout]
    └── clear tokens → status=unauthenticated → /login
```
