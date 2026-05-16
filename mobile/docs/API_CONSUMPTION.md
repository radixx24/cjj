# Consumo de la API

Este documento lista todos los endpoints del backend que la app consume,
con su método, headers, body, respuesta esperada, errores posibles y la
relación con cada pantalla / repository.

> **Base URL**: configurable en `lib/core/config/app_config.dart` mediante
> `--dart-define=API_BASE_URL=...`. Las rutas listadas son relativas a esa
> base (sin host).

---

## 1. Tabla resumen

| # | Método | Path | Pantalla principal | Repository | Auth |
|---|---|---|---|---|---|
| 1 | POST | `/auth/login/` | LoginScreen | AuthRepository | No |
| 2 | POST | `/auth/refresh/` | (interceptor) | — | No (envía refresh) |
| 3 | GET  | `/auth/me/` | Splash/Profile | AuthRepository | Sí |
| 4 | GET  | `/case-files/` | CaseFileListScreen | CaseFilesRepository | Sí |
| 5 | POST | `/case-files/` | CaseFileFormScreen | CaseFilesRepository | Sí |
| 6 | GET  | `/case-files/{id}/` | CaseFileDetailScreen | CaseFilesRepository | Sí |
| 7 | PATCH| `/case-files/{id}/` | CaseFileFormScreen (edición) | CaseFilesRepository | Sí |
| 8 | DELETE| `/case-files/{id}/` | CaseFileDetailScreen | CaseFilesRepository | Sí |
| 9 | GET  | `/case-files/{id}/members/` | CaseFileMembersScreen | MembersRepository | Sí |
| 10| POST | `/case-files/{id}/members/` | AddMemberScreen | MembersRepository | Sí |
| 11| PATCH| `/case-files/{id}/members/{member_id}/` | CaseFileMembersScreen | MembersRepository | Sí |
| 12| DELETE| `/case-files/{id}/members/{member_id}/` | CaseFileMembersScreen | MembersRepository | Sí |
| 13| GET  | `/case-files/{id}/notifications/` | NotificationListScreen (modo cf) | NotificationsRepository | Sí |
| 14| GET  | `/notifications/` | NotificationListScreen (global) | NotificationsRepository | Sí |
| 15| GET  | `/notifications/{id}/` | NotificationDetailScreen | NotificationsRepository | Sí |

---

## 2. Headers comunes

- `Accept: application/json`
- `Content-Type: application/json` (en POST/PATCH)
- `Authorization: Bearer <access_token>` en todo endpoint protegido. El
  `AuthInterceptor` lo añade automáticamente.

---

## 3. Detalle por endpoint

### 3.1 `POST /auth/login/`

Request:

```json
{
  "username": "jdoe",
  "password": "secret123"
}
```

Response 200:

```json
{
  "access": "<jwt-access>",
  "refresh": "<jwt-refresh>"
}
```

Errores típicos:
- `400`: payload inválido.
- `401`: credenciales inválidas.
- `429`: rate limiting del backend.

---

### 3.2 `POST /auth/refresh/`

Request:

```json
{ "refresh": "<jwt-refresh>" }
```

Response 200:

```json
{ "access": "<new-jwt-access>", "refresh": "<optional-rotated>" }
```

Usado **solo** por el `AuthInterceptor` (`lib/core/api/auth_interceptor.dart`).
Si responde 401, la app marca la sesión como expirada y redirige a login.

---

### 3.3 `GET /auth/me/`

Response 200:

```json
{
  "id": 12,
  "username": "jdoe",
  "email": "jdoe@example.com",
  "first_name": "Juan",
  "last_name": "Doe"
}
```

Errores: `401` (token inválido), `403` (deshabilitado).

---

### 3.4 `GET /case-files/`

Response 200 (paginado o lista plana):

```json
{
  "results": [
    {
      "id": 7,
      "code": "EXP-2025-00123",
      "title": "Demanda Ejecutiva XYZ",
      "court": "Juzgado Civil 3",
      "created_at": "2025-04-10T13:22:00Z",
      "updated_at": "2025-04-12T08:15:00Z",
      "current_user_role": "owner",
      "members_count": 3
    }
  ]
}
```

Errores: `401`.

---

### 3.5 `POST /case-files/`

Request:

```json
{
  "code": "EXP-2025-00124",
  "title": "Nuevo expediente",
  "court": "Juzgado Civil 1",
  "description": "Detalles..."
}
```

Response 201: objeto creado. El usuario que crea queda como `owner`.
Errores: `400` (validación), `401`, `403`.

---

### 3.6 `GET /case-files/{id}/`

Response 200: mismo esquema que en la lista, con descripción completa.
Errores: `401`, `403` (no es miembro), `404`.

---

### 3.7 `PATCH /case-files/{id}/`

Solo `owner` o `admin`. Request: cualquier subconjunto de
`{code, title, court, description}`.
Errores: `400`, `401`, `403`, `404`.

---

### 3.8 `DELETE /case-files/{id}/`

Solo `owner`. Response 204.
Errores: `401`, `403`, `404`.

---

### 3.9 `GET /case-files/{id}/members/`

Response 200:

```json
[
  {
    "id": 31,
    "user": {"id": 12, "username": "jdoe", "email": "jdoe@x"},
    "role": "owner"
  },
  {
    "id": 32,
    "user": {"id": 25, "username": "ana", "email": "ana@x"},
    "role": "admin"
  }
]
```

Errores: `401`, `403` (no miembro), `404`.

---

### 3.10 `POST /case-files/{id}/members/`

Solo `owner` o `admin`.

Request:

```json
{ "username": "ana", "role": "admin" }
```

Response 201: el `CaseFileMember` creado.
Errores:
- `400`: usuario inexistente, ya es miembro, rol no permitido.
- `403`: el usuario actual no es owner/admin.

---

### 3.11 `PATCH /case-files/{id}/members/{member_id}/`

Solo `owner`. Cambia el rol de un miembro existente (no del propio owner).

Request: `{"role": "viewer"}`.
Errores: `400`, `403`, `404`.

---

### 3.12 `DELETE /case-files/{id}/members/{member_id}/`

Solo `owner`. Response 204.
Errores: `403`, `404`.

---

### 3.13 `GET /case-files/{id}/notifications/`

Response 200: lista de notificaciones del expediente, ordenadas por fecha
de publicación descendente. Cada item:

```json
{
  "id": 42,
  "case_file": 7,
  "case_file_code": "EXP-2025-00123",
  "title": "Acuerdo",
  "body": "Texto completo de la notificación...",
  "published_at": "2025-04-15T08:00:00Z",
  "fetched_at": "2025-04-15T08:05:00Z",
  "fingerprint": "sha256:..."
}
```

Errores: `401`, `403`, `404`.

---

### 3.14 `GET /notifications/`

Lista todas las notificaciones visibles para el usuario (de todos sus
expedientes). El backend filtra por `members__user=request.user`.

---

### 3.15 `GET /notifications/{id}/`

Devuelve el detalle. Errores: `401`, `403`, `404`.

---

## 4. Uso del Bearer Token

Toda request a la API (excepto `/auth/login/` y `/auth/refresh/`) lleva el
header `Authorization: Bearer <access_token>`. La inyección la hace el
`AuthInterceptor` leyendo el token en memoria (`SecureTokenStorage`).

Ejemplo crudo:

```http
GET /api/case-files/ HTTP/1.1
Host: backend.midominio.com
Authorization: Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...
Accept: application/json
```

Si el access_token expiró (`401`):

```
1. Interceptor detecta 401 → llama POST /auth/refresh/.
2. Si responde 200, guarda el nuevo access_token y reintenta la request
   original con el nuevo Bearer.
3. Si responde error, limpia tokens y la app navega a /login.
```

Ver `docs/AUTH_FLOW.md` para el diagrama completo.

---

## 5. Errores y su origen

| Código | Significado | Tratamiento en app |
|---|---|---|
| 400 | Validación / payload inválido | Se muestra `detail` o campos en `serverError`. |
| 401 | No autenticado / token inválido | Interceptor intenta refresh; si falla, va a `/login`. |
| 403 | Sin permisos | Se muestra `ErrorView` con `e.message`. |
| 404 | Recurso no encontrado | Se muestra `ErrorView`; ofrece reintento. |
| 5xx | Error servidor | Mensaje genérico + reintento. |
| Network / Timeout | Sin conexión, DNS, lentitud | Mensaje específico por categoría. |
