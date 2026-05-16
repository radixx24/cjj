# Pantallas

Cada pantalla del prototipo, sus datos, endpoints, estados y navegación.

---

## 1. SplashScreen (AuthGate)

Archivo: `lib/features/auth/screens/splash_screen.dart`.

- **Propósito**: decidir si el usuario tiene sesión válida antes de
  mostrar contenido.
- **Datos**: ninguno visible; usa `AuthController.bootstrap()`.
- **Endpoint**: `GET /api/auth/me/` (vía bootstrap).
- **Estado de carga**: spinner siempre visible.
- **Estado de error**: si /me/ falla con 401, sesión expirada (deriva al login).
- **Estado vacío**: N/A.
- **Acciones**: ninguna.
- **Navegación**: el router redirige a `/login` o `/case-files` según
  `AuthStatus`.

---

## 2. LoginScreen

Archivo: `lib/features/auth/screens/login_screen.dart`.

- **Propósito**: autenticar al usuario.
- **Datos**: formulario `username` + `password`.
- **Endpoint**: `POST /api/auth/login/` + `GET /api/auth/me/`.
- **Estado de carga**: botón deshabilitado con spinner.
- **Estado de error**: mensaje del backend bajo el formulario.
- **Estado vacío**: N/A.
- **Acciones**: enviar formulario.
- **Navegación**: al éxito → `/case-files`. En estado `expired` muestra
  aviso "Su sesión expiró".

---

## 3. CaseFileListScreen

Archivo: `lib/features/case_files/screens/case_file_list_screen.dart`.

- **Propósito**: listar los expedientes del usuario autenticado.
- **Datos**: lista de `CaseFile` (`code`, `title`, `court`,
  `current_user_role`).
- **Endpoint**: `GET /api/case-files/`.
- **Estado de carga**: `LoadingView` con mensaje "Cargando expedientes…".
- **Estado de error**: `ErrorView` con reintento.
- **Estado vacío**: `EmptyView` + botón "Registrar expediente".
- **Acciones**:
  - Pull-to-refresh.
  - FAB "+" → `/case-files/new`.
  - AppBar → notificaciones globales, perfil.
- **Navegación**:
  - Tap item → `/case-files/{id}`.
  - Icono `notifications_outlined` → `/notifications`.
  - Icono `account_circle_outlined` → `/profile`.

---

## 4. CaseFileDetailScreen

Archivo: `lib/features/case_files/screens/case_file_detail_screen.dart`.

- **Propósito**: mostrar todos los datos de un expediente y exponer
  acciones según el rol del usuario.
- **Datos**: `CaseFile` completo + `currentUserRole`.
- **Endpoint**: `GET /api/case-files/{id}/`.
- **Estado de carga**: `LoadingView`.
- **Estado de error**: `ErrorView` con reintento.
- **Estado vacío**: N/A.
- **Acciones** (filtradas por rol):
  - Ver notificaciones → `/case-files/{id}/notifications`.
  - Ver miembros → `/case-files/{id}/members`.
  - Editar → `/case-files/{id}/edit` (owner, admin).
  - Compartir → `/case-files/{id}/members/new` (owner, admin).
  - Eliminar (owner) — confirmación + `DELETE`.

---

## 5. CaseFileFormScreen (creación / edición)

Archivo: `lib/features/case_files/screens/case_file_form_screen.dart`.

- **Propósito**: registrar un nuevo expediente o editar uno existente.
- **Datos**: formulario `code`, `title`, `court`, `description`.
- **Endpoints**:
  - Creación: `POST /api/case-files/`.
  - Edición: `PATCH /api/case-files/{id}/`.
- **Estado de carga**: spinner en el botón principal.
- **Estado de error**: texto bajo el formulario (`serverError`).
- **Estado vacío**: N/A.
- **Acciones**: enviar formulario.
- **Navegación**: `context.pop()` al éxito; los providers de lista y
  detalle se invalidan automáticamente.

---

## 6. CaseFileMembersScreen

Archivo: `lib/features/members/screens/case_file_members_screen.dart`.

- **Propósito**: ver y administrar los miembros de un expediente.
- **Datos**: lista de `CaseFileMember`.
- **Endpoint**: `GET /api/case-files/{id}/members/`.
- **Estado de carga**: `LoadingView`.
- **Estado de error**: `ErrorView` con reintento.
- **Estado vacío**: `EmptyView` "Este expediente aún no tiene miembros adicionales".
- **Acciones** (según rol del usuario actual sobre el expediente):
  - FAB "Agregar" (owner, admin) → `AddMemberScreen`.
  - PopupMenu por miembro (solo owner, salvo sobre el propio owner):
    - Cambiar rol → `PATCH ...members/{member_id}/`.
    - Quitar miembro → `DELETE ...members/{member_id}/`.

---

## 7. AddMemberScreen

Archivo: `lib/features/members/screens/add_member_screen.dart`.

- **Propósito**: agregar un miembro (compartir) a un expediente.
- **Datos**: formulario `username` + dropdown de rol (`admin` / `viewer`).
- **Endpoint**: `POST /api/case-files/{id}/members/`.
- **Estado de carga**: spinner en el botón.
- **Estado de error**: texto bajo el formulario.
- **Estado vacío**: N/A.
- **Acciones**: enviar formulario.
- **Navegación**: `context.pop()` al éxito; refresca la lista de miembros.

---

## 8. NotificationListScreen

Archivo: `lib/features/notifications/screens/notification_list_screen.dart`.

- **Propósito**: listar el historial de notificaciones.
- **Datos**: lista de `CaseNotification`.
- **Endpoints**:
  - Modo global: `GET /api/notifications/`.
  - Modo por expediente: `GET /api/case-files/{id}/notifications/`.
- **Estado de carga**: `LoadingView`.
- **Estado de error**: `ErrorView` con reintento.
- **Estado vacío**: `EmptyView` "No hay notificaciones registradas todavía".
- **Acciones**: pull-to-refresh. Tap → detalle.
- **Navegación**: `/notifications/{id}`.

---

## 9. NotificationDetailScreen

Archivo: `lib/features/notifications/screens/notification_detail_screen.dart`.

- **Propósito**: ver el contenido completo de una notificación.
- **Datos**: `CaseNotification` (título, expediente, fechas, body,
  fingerprint).
- **Endpoint**: `GET /api/notifications/{id}/`.
- **Estado de carga**: `LoadingView`.
- **Estado de error**: `ErrorView` con reintento.
- **Estado vacío**: N/A (si existe el detalle).
- **Acciones**: ninguna (solo lectura).
- **Navegación**: back.

---

## 10. ProfileScreen

Archivo: `lib/features/profile/screens/profile_screen.dart`.

- **Propósito**: mostrar el usuario autenticado y permitir cerrar sesión.
- **Datos**: `AuthUser` actual.
- **Endpoint**: ninguno (lee del estado del controller, que se pobló con
  `/auth/me/`).
- **Estado de carga**: N/A (la sesión ya está cargada cuando se navega aquí).
- **Estado de error**: N/A.
- **Estado vacío**: si no hay `user`, muestra placeholders.
- **Acciones**: "Cerrar sesión".
- **Navegación**: al cerrar sesión, el router empuja a `/login`.
