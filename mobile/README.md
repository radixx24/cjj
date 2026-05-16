# CJJ Notificaciones — App móvil (Flutter)

Cliente Android (Flutter) del **Gestor de Notificaciones Judiciales** que
consume la API DRF (Django REST Framework) ya existente. Permite a un usuario
autenticarse con JWT, consultar y gestionar expedientes judiciales asociados
a su cuenta, compartirlos con otros usuarios según permisos por rol, y
revisar el historial de notificaciones obtenidas por scraping desde el
backend.

> La app **no ejecuta scraping**. Solo lee resultados ya almacenados en el
> backend. El scraping se ejecuta vía `python manage.py
> scrape_case_notifications` en el servidor.

---

## 1. Objetivo de la APK

- Iniciar sesión con `username` / `password` contra `POST /api/auth/login/`.
- Mantener una sesión segura mediante **JWT** (access + refresh) con
  renovación automática del `access_token`.
- Listar y administrar **expedientes judiciales** del usuario autenticado.
- Gestionar **miembros** (compartir expediente) con roles `owner`, `admin`,
  `viewer`.
- Consultar **historial de notificaciones** por expediente o globalmente.
- Manejar de forma consistente los estados de carga, error, sesión expirada
  y datos vacíos.

---

## 2. Tecnologías usadas

| Capa | Tecnología | Por qué |
|---|---|---|
| Lenguaje | Dart 3 | Lenguaje de Flutter, null-safety, isolates. |
| Framework | Flutter (Material 3) | UI declarativa, una sola base para Android. |
| HTTP | Dio 5 | Interceptors, timeouts, manejo robusto de errores. |
| Estado | Riverpod 2 | Compile-safe, testeable, sin BuildContext. |
| Navegación | go_router 14 | Rutas declarativas + redirects basados en estado. |
| Almacenamiento | flutter_secure_storage | Keystore + EncryptedSharedPreferences. |
| Fechas | intl | Formato `dd/MM/yyyy HH:mm` consistente. |
| JWT | jwt_decoder | Solo lectura local; el backend valida. |

---

## 3. Requisitos previos

- **Flutter SDK** estable (>= 3.19). Instalación: <https://docs.flutter.dev/get-started/install>.
- **Android Studio** o **command-line tools** con:
  - Android SDK Platform 34
  - Android SDK Build-Tools
  - Plataforma `cmdline-tools`
- **JDK 17** (necesario para el plugin Android Gradle 8.x).
- Un dispositivo físico o emulador con API >= 23 (Android 6.0).
- Acceso al backend DRF corriendo localmente o en un servidor accesible.

Validar la instalación:

```bash
flutter doctor -v
```

---

## 4. Instalación de Flutter (rápido)

Linux:

```bash
sudo apt-get install -y curl git unzip xz-utils zip libglu1-mesa
git clone https://github.com/flutter/flutter.git -b stable ~/flutter
export PATH="$HOME/flutter/bin:$PATH"
flutter --version
```

macOS (con Homebrew):

```bash
brew install --cask flutter
```

Aceptar licencias de Android:

```bash
flutter doctor --android-licenses
```

---

## 5. Instalación de dependencias del proyecto

Desde `mobile/`:

```bash
cd mobile
flutter pub get
```

---

## 6. Configuración de la URL base de la API

La URL del backend NO está hardcodeada. Se inyecta con `--dart-define`:

```bash
flutter run --dart-define=API_BASE_URL=https://backend.midominio.com/api
```

Valor por defecto (si no se pasa): `http://10.0.2.2:8000/api`
(que apunta al `localhost` del host desde un **emulador Android**).

Para dispositivos físicos: usar la **IP de su PC** dentro de la LAN
(p. ej. `http://192.168.1.42:8000/api`) o un servidor HTTPS público.

Ver `lib/core/config/app_config.dart` y `docs/BUILD_APK.md`.

---

## 7. Cómo ejecutar en desarrollo

```bash
flutter devices
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api
```

`r` para hot-reload, `R` para hot-restart.

---

## 8. Cómo compilar APK

APK debug (para pruebas internas):

```bash
flutter build apk --debug \
  --dart-define=API_BASE_URL=https://backend.midominio.com/api
```

APK release (firmada con la key del proyecto, ver `docs/BUILD_APK.md`):

```bash
flutter build apk --release \
  --dart-define=API_BASE_URL=https://backend.midominio.com/api
```

Salida: `build/app/outputs/flutter-apk/app-release.apk`.

---

## 9. Cómo probar login

1. Levantar el backend DRF (`python manage.py runserver 0.0.0.0:8000`).
2. Crear un usuario:
   ```bash
   python manage.py createsuperuser
   ```
3. Ejecutar la app apuntando al backend (ver paso 7).
4. En la pantalla de login ingresar el `username` y `password` creados.
5. Tras el login se navega automáticamente a la lista de expedientes.

---

## 10. Cómo limpiar caché y token local

La app no guarda caché de datos (solo tokens). Para borrar tokens:

- Desde la app: pantalla **Cuenta** → **Cerrar sesión**.
- Por dispositivo (sin abrir la app): `Ajustes → Apps → CJJ Notificaciones →
  Almacenamiento → Borrar datos`.

Para limpiar todo el build local:

```bash
flutter clean
flutter pub get
```

---

## 11. Estructura de carpetas

```
mobile/
├── android/                  # Configuración Android (Gradle, manifest, etc.)
├── lib/
│   ├── main.dart             # Punto de entrada
│   ├── app/                  # Bootstrap: app, router, theme
│   ├── core/                 # Infraestructura compartida
│   │   ├── api/              # Dio, endpoints, interceptor
│   │   ├── storage/          # Tokens seguros
│   │   ├── errors/           # ApiException unificada
│   │   ├── config/           # AppConfig (URL base, timeouts)
│   │   ├── utils/            # Formateadores
│   │   └── widgets/          # LoadingView / ErrorView / EmptyView
│   └── features/
│       ├── auth/             # Login, sesión, AuthGate
│       ├── case_files/       # Expedientes: lista, detalle, formulario
│       ├── members/          # Miembros y compartir
│       ├── notifications/    # Historial de notificaciones
│       └── profile/          # Perfil / cerrar sesión
├── docs/                     # Documentación técnica
├── pubspec.yaml
└── README.md
```

Cada feature sigue la misma forma: `data/`, `models/`, `controllers/`,
`screens/`.

---

## 12. Flujo general de la app

```
Splash (AuthGate)
   │
   ├─ tokens válidos → /case-files (lista)
   │       │
   │       ├─ tap expediente → /case-files/{id} (detalle)
   │       │     ├─ Editar (owner/admin)
   │       │     ├─ Compartir (owner/admin) → AddMemberScreen
   │       │     ├─ Miembros               → CaseFileMembersScreen
   │       │     ├─ Notificaciones         → NotificationListScreen(cf)
   │       │     └─ Eliminar (owner)
   │       │
   │       ├─ FAB "+"  → /case-files/new (formulario)
   │       └─ AppBar  → /notifications (global) / /profile
   │
   └─ sin tokens → /login → al éxito, /case-files
```

---

## 13. Flujo de autenticación JWT (resumen)

1. `POST /api/auth/login/` con `username` y `password`.
2. Se reciben `access` + `refresh` y se guardan en `flutter_secure_storage`.
3. El `AuthInterceptor` añade `Authorization: Bearer <access>` en cada
   request a la API.
4. Ante un `401`, el interceptor llama a `POST /api/auth/refresh/`. Si
   responde nuevos tokens, reintenta la request original automáticamente.
5. Si el refresh falla, se borran los tokens y la app navega a `/login`
   con el mensaje `Sesión expirada`.

Detalle completo en [`docs/AUTH_FLOW.md`](docs/AUTH_FLOW.md).

---

## 14. Recomendaciones de seguridad

- Nunca commitee URLs internas, credenciales o tokens.
- En producción, **siempre HTTPS** (Android bloquea cleartext por defecto;
  ver `AndroidManifest.xml`).
- Los permisos del frontend son solo UX; el backend es la fuente de verdad.
- Si pierde el dispositivo, el atacante necesitaría además vulnerar
  Keystore + el código PIN/biometría del dispositivo.

Detalle completo en [`docs/SECURITY.md`](docs/SECURITY.md).

---

## 15. Documentación adicional

- [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) — arquitectura por capas.
- [`docs/API_CONSUMPTION.md`](docs/API_CONSUMPTION.md) — endpoints en detalle.
- [`docs/AUTH_FLOW.md`](docs/AUTH_FLOW.md) — JWT, refresh, expiración.
- [`docs/ROLE_PERMISSIONS.md`](docs/ROLE_PERMISSIONS.md) — qué puede hacer cada rol.
- [`docs/SCREENS.md`](docs/SCREENS.md) — cada pantalla, su endpoint y sus estados.
- [`docs/BUILD_APK.md`](docs/BUILD_APK.md) — generar APK debug / release.
- [`docs/SECURITY.md`](docs/SECURITY.md) — recomendaciones de seguridad.
