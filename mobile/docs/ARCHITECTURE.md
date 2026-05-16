# Arquitectura — App móvil CJJ Notificaciones

Este documento describe la arquitectura interna de la app Flutter, su
relación con el backend DRF y los criterios de diseño que se siguen para
mantenerla simple, testeable y segura.

---

## 1. Visión general

La app sigue una **arquitectura por capas + features**:

```
┌──────────────────────────────────────────────┐
│                    UI                        │
│  Pantallas (Widgets) + estados visuales      │
└──────────────────────────────────────────────┘
                   │  (lee/escribe vía providers)
                   ▼
┌──────────────────────────────────────────────┐
│        Controllers / Providers (Riverpod)    │
│  StateNotifier, Future/StateProvider         │
└──────────────────────────────────────────────┘
                   │  (llama a repositories)
                   ▼
┌──────────────────────────────────────────────┐
│              Repositories                    │
│  Conocen los endpoints concretos             │
└──────────────────────────────────────────────┘
                   │  (HTTP vía ApiClient/Dio)
                   ▼
┌──────────────────────────────────────────────┐
│        Core API: ApiClient + Dio + Auth      │
│  Bearer token + refresh + manejo de errores  │
└──────────────────────────────────────────────┘
                   │  HTTPS
                   ▼
┌──────────────────────────────────────────────┐
│              Backend Django DRF              │
│   JWT, DRF, scraping management command      │
└──────────────────────────────────────────────┘
```

**Regla fuerte:** una pantalla **nunca** llama a Dio o a un endpoint
directamente. Siempre lo hace a través de un controller/provider que a su
vez consume un repository.

---

## 2. Relación entre backend DRF y app Flutter

- El backend Django REST Framework expone una API JSON protegida con JWT.
- El backend gestiona scraping (vía `management command`, no por HTTP),
  deduplicación con fingerprint SHA-256, permisos por objeto, y auditoría.
- La app Flutter **solo** consume endpoints REST. No corre scraping ni
  abre puertos.
- La app respeta los modelos del backend (CaseFile, Member, Notification).
  El parsing de JSON está concentrado en los `*.fromJson` de cada modelo
  para tolerar pequeñas variaciones del serializer.

---

## 3. Carpetas

| Carpeta | Rol |
|---|---|
| `lib/main.dart` | Bootstrap mínimo (binding, ProviderScope, CjjApp). |
| `lib/app/` | Configuración: `app.dart`, `theme.dart`, `router.dart`. |
| `lib/core/api/` | Dio, endpoints, interceptor JWT. |
| `lib/core/storage/` | `SecureTokenStorage` (tokens cifrados). |
| `lib/core/errors/` | `ApiException` y sus categorías. |
| `lib/core/config/` | `AppConfig` (URL base, timeouts). |
| `lib/core/widgets/` | Widgets reutilizables (`LoadingView`, `ErrorView`, `EmptyView`). |
| `lib/core/utils/` | Utilidades (formateo de fechas). |
| `lib/features/<x>/data/` | Repositories: conocen endpoints. |
| `lib/features/<x>/models/` | Modelos serializables. |
| `lib/features/<x>/controllers/` | Providers/StateNotifiers. |
| `lib/features/<x>/screens/` | Widgets de pantalla. |

---

## 4. Features

### 4.1 `auth`

- Modelos: `AuthUser`, `TokenPair`.
- Repository: `AuthRepository` (login + me).
- Controller: `AuthController` (status, login, logout, bootstrap,
  markSessionExpired).
- Pantallas: `SplashScreen` (AuthGate), `LoginScreen`.

### 4.2 `case_files`

- Modelos: `CaseFile`, `CaseFileRole` (enum con capacidades derivadas).
- Repository: `CaseFilesRepository` (CRUD).
- Controllers: `caseFilesListProvider`, `caseFileDetailProvider`,
  `CaseFilesMutator`.
- Pantallas: `CaseFileListScreen`, `CaseFileDetailScreen`,
  `CaseFileFormScreen`.

### 4.3 `members`

- Modelo: `CaseFileMember`.
- Repository: `MembersRepository`.
- Controllers: `membersListProvider`, `MembersMutator`.
- Pantallas: `CaseFileMembersScreen`, `AddMemberScreen`.

### 4.4 `notifications`

- Modelo: `CaseNotification`.
- Repository: `NotificationsRepository`.
- Controllers: `allNotificationsProvider`, `caseFileNotificationsProvider`,
  `notificationDetailProvider`.
- Pantallas: `NotificationListScreen`, `NotificationDetailScreen`.

### 4.5 `profile`

- Solo presentación: muestra el `AuthUser` y permite cerrar sesión.

---

## 5. Flujo de datos

```
UI Widget
   │  ref.watch(provider)
   ▼
Riverpod Provider / StateNotifier
   │  llama a método del repository
   ▼
Repository
   │  api.get/post/patch/delete(path, ...)
   ▼
ApiClient (Dio)
   ├─ AuthInterceptor.onRequest  → añade Bearer
   ├─ HTTPS al backend
   ├─ Respuesta 2xx              → mapeo en repository → modelo
   └─ Error                      → ApiException.fromDio → propagado al UI
```

El **UI nunca atrapa `DioException`**; siempre `ApiException`. Esto
desacopla la capa HTTP de las pantallas.

---

## 6. Manejo de errores

- Toda llamada de `ApiClient` envuelve `DioException` en `ApiException`.
- `ApiException` clasifica el error (`ApiErrorKind`) y extrae un mensaje
  legible del payload DRF (`detail`, errores por campo, etc.).
- Pantallas usan `ErrorView` para mostrar `e.message` y un botón de
  reintento que `ref.invalidate(...)` el provider correspondiente.
- Errores no recuperables (sesión expirada) se manejan a nivel
  interceptor + router.

---

## 7. Manejo de sesión

- Al arrancar, `SplashScreen` invoca `AuthController.bootstrap()`.
- Si hay tokens en `SecureTokenStorage`, intenta `GET /auth/me/` para
  validar.
- Mientras el status es `unknown`, el router fuerza estar en `/splash`.
- Cuando pasa a `authenticated`, el router redirige a `/case-files`.
- Logout: limpia tokens del storage; el `redirect` del router empuja a
  `/login`.

---

## 8. Manejo de refresh token

El `AuthInterceptor` (en `lib/core/api/auth_interceptor.dart`):

1. Inyecta el `Authorization: Bearer <access>` salvo en `/auth/login/` y
   `/auth/refresh/`.
2. Si una respuesta es `401` en un endpoint protegido y aún hay
   `refresh_token`, llama una sola vez a `/auth/refresh/` usando un
   **Dio separado** (`_refreshDio`) para evitar recursión.
3. Si el refresh devuelve nuevos tokens, los guarda y reintenta la
   request original con el nuevo header.
4. Si el refresh falla, limpia tokens y emite la señal
   `sessionExpiredSignalProvider`. El `AuthController` la escucha y pasa
   a estado `expired`; el router redirige a `/login`.
5. Si llegan varios 401 en paralelo, todos esperan **una sola** llamada
   de refresh (`_ongoingRefresh`).

---

## 9. Manejo de permisos por rol

- El backend es la autoridad final. El frontend solo decide qué botones
  mostrar.
- El rol se obtiene del campo `current_user_role` (o `role`) de cada
  `CaseFile`.
- `CaseFileRole` declara helpers (`canEdit`, `canDelete`, `canShare`,
  `canChangeRoles`) usados desde las pantallas.

Detalle: ver [`ROLE_PERMISSIONS.md`](ROLE_PERMISSIONS.md).

---

## 10. Justificación técnica

- **Flutter**: una sola base de código para Android (y, potencialmente,
  iOS/web), Material 3 nativo, hot reload, integración fácil con Dio.
- **Dio**: superior al `http` package para casos reales: interceptors,
  timeouts diferenciados, transformación de errores, `fetch` para
  reintentos idempotentes (clave para el refresh JWT).
- **Riverpod**: estado fuera del árbol de widgets, compile-safe, sin
  `BuildContext`, ideal para combinar con un `GoRouter` que reacciona a
  cambios de sesión.
- **GoRouter**: navegación declarativa + `redirect` global → la lógica de
  "si no estoy logueado, mándame a login" se concentra en un solo lugar.
- **flutter_secure_storage**: en Android usa Keystore +
  `EncryptedSharedPreferences`, lo que sobrevive a backups normales y
  pone una barrera real a accesos triviales al token (a diferencia de
  `shared_preferences`).
