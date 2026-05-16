# Permisos por rol

La app reconoce tres roles posibles del usuario autenticado sobre un
expediente: `owner`, `admin`, `viewer`. El backend es la autoridad final:
el frontend solo decide qué controles renderizar para una experiencia
coherente.

---

## 1. Tabla de capacidades

| Acción | owner | admin | viewer |
|---|:---:|:---:|:---:|
| Ver detalle del expediente | ✅ | ✅ | ✅ |
| Ver miembros | ✅ | ✅ | ✅ |
| Ver notificaciones | ✅ | ✅ | ✅ |
| Editar campos del expediente | ✅ | ✅ | ❌ |
| Compartir / agregar miembro | ✅ | ✅ | ❌ |
| Cambiar rol de un miembro | ✅ | ❌ | ❌ |
| Quitar miembro | ✅ | ❌ | ❌ |
| Eliminar expediente | ✅ | ❌ | ❌ |

---

## 2. Cómo se reflejan en la UI

Archivo de referencia: `lib/features/case_files/models/case_file_role.dart`.

```dart
enum CaseFileRole {
  owner,
  admin,
  viewer,
  unknown;

  bool get canEdit => this == owner || this == admin;
  bool get canDelete => this == owner;
  bool get canShare => this == owner || this == admin;
  bool get canChangeRoles => this == owner;
  bool get canViewNotifications =>
      this == owner || this == admin || this == viewer;
}
```

### CaseFileDetailScreen

- "Editar expediente" → visible solo si `role.canEdit`.
- "Compartir / agregar miembro" → solo si `role.canShare`.
- "Eliminar expediente" → solo si `role.canDelete`.

### CaseFileMembersScreen

- FAB "Agregar" → solo si `role.canShare`.
- Menú por miembro ("Cambiar rol", "Quitar miembro") → solo si
  `role.canChangeRoles` y el miembro no es el `owner`.

### AddMemberScreen

- Solo accesible vía la pantalla de detalle o de miembros, lo que ya
  asume permiso. Si un viewer fuerza la URL `/case-files/{id}/members/new`,
  el backend responderá 403 al `POST`.

---

## 3. Validación en frontend

```dart
if (role.canShare) {
  // mostrar botón
}
```

**Importante:** esto **no** sustituye la validación del backend. Un cliente
modificado podría enviar igualmente la petición; el backend responderá
`403` y la app la mostrará como `ApiException` no destructiva.

---

## 4. Casos de ejemplo

### 4.1 owner comparte expediente

1. owner abre `CaseFileDetailScreen`.
2. La UI muestra "Compartir / agregar miembro" porque
   `role.canShare == true`.
3. Tap → `AddMemberScreen`.
4. Ingresa `username` y selecciona rol `admin` o `viewer`.
5. `POST /case-files/{id}/members/` → 201.
6. Se invalida `membersListProvider(id)` y la lista se refresca.

### 4.2 admin agrega viewer

1. admin abre `CaseFileMembersScreen`.
2. FAB "Agregar" aparece porque `role.canShare`.
3. En `AddMemberScreen` selecciona rol `viewer`.
4. `POST` → 201. Si el username no existe, backend responde 400 y la
   pantalla muestra el mensaje del backend.

### 4.3 viewer intenta editar

1. viewer abre `CaseFileDetailScreen`.
2. El botón "Editar" **no se renderiza** porque `role.canEdit == false`.
3. Aun si el viewer construyera el `PATCH` manualmente, el backend
   responderá `403` y la app lo mostrará como `ApiException`.

### 4.4 admin intenta eliminar owner

1. admin abre `CaseFileMembersScreen`.
2. El menú "Cambiar rol / Quitar miembro" del owner **no aparece**
   porque `canChangeRoles == false` para un admin.
3. Si el admin hiciera un `DELETE` directo, el backend responde `403`.

### 4.5 sesión cambia de rol durante una sesión activa

- Si un owner degrada a otro usuario a `viewer` mientras éste tiene la app
  abierta: el siguiente `pull-to-refresh` traerá el nuevo `current_user_role`
  y la UI se reajustará. No se requiere recargar la app.
