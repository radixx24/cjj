# Seguridad

Recomendaciones aplicadas en el código y prácticas obligatorias para
mantener la app segura en producción.

---

## 1. No guardar tokens en almacenamiento inseguro

- **Nunca** persistir `access_token` o `refresh_token` en
  `SharedPreferences` planas, en archivos del filesystem, en bases de
  datos locales sin cifrado, ni en variables globales en memoria sin
  control.
- La app usa **`flutter_secure_storage`**, que en Android delega en:
  - `EncryptedSharedPreferences` (AES-256, GCM, claves protegidas con
    Keystore).
  - Android Keystore (claves no exportables, protegidas por hardware si
    el dispositivo lo soporta).
- Acceso centralizado en `lib/core/storage/secure_token_storage.dart`.
  Ninguna otra parte del código debe leer/escribir tokens.

---

## 2. Uso correcto de flutter_secure_storage

Configuración aplicada:

```dart
const FlutterSecureStorage(
  aOptions: AndroidOptions(encryptedSharedPreferences: true),
)
```

- `encryptedSharedPreferences: true` evita problemas de migración con
  versiones antiguas del plugin.
- Las claves usadas son `cjj_access_token` y `cjj_refresh_token`.
- Tras leerlas una vez en el arranque, quedan cacheadas en memoria solo
  dentro de la instancia de `SecureTokenStorage` (no como variables
  globales). Al hacer logout o expiración, se limpian en disco y en RAM.

---

## 3. HTTPS en producción

- El `AndroidManifest.xml` declara
  `android:usesCleartextTraffic="false"` → Android bloquea por defecto
  cualquier request a `http://` en builds release.
- Si una API expone HTTPS con un certificado válido (Let's Encrypt o CA
  reconocida), no se requiere ningún ajuste extra.
- Para certificados internos (self-signed) **no agregar** trust manager
  laxo. Lo correcto es:
  1. Distribuir el certificado raíz al dispositivo, o
  2. Usar pinning vía `dio` interceptor solo si el cert está controlado.

---

## 4. Riesgos de exponer URLs del backend

- La URL del backend se inyecta con `--dart-define=API_BASE_URL=...` en
  tiempo de compilación. Esto evita commitear URLs en el repo.
- En APKs distribuidas, esa URL queda visible (cualquiera puede
  decompilar la APK). Por eso:
  - La URL no es un secreto; lo que la protege es JWT + permisos del
    backend.
  - Endpoints **públicos** sensibles no deben confiar en oscuridad.
  - Si el backend expone endpoints internos (no consumidos por la app),
    no deben quedar accesibles desde Internet.

---

## 5. Expiración de JWT

- El backend define la duración de `access_token` (recomendado: 5-15 min)
  y `refresh_token` (recomendado: 1-7 días).
- La app **no** decide si el token está vencido leyéndolo localmente:
  envía la request y reacciona al `401`. Esto evita problemas si el reloj
  del dispositivo está desincronizado.
- Si se desea mostrar pre-aviso "su sesión vence en X", se puede usar
  `jwt_decoder` para leer el `exp`, pero **nunca** confiar en eso para
  decisiones de seguridad.

---

## 6. Manejo de errores 401 / 403

- **401**: el interceptor lo trata como "access expirado": intenta un
  único refresh; si falla, sesión expirada → login.
- **403**: el usuario está autenticado pero no tiene permisos. NO se
  intenta refresh; se propaga el `ApiException` y la pantalla muestra
  el mensaje del backend. Esto típicamente indica que el rol cambió o
  que el usuario fuerza acciones que la UI ocultaría.

---

## 7. No confiar en permisos solo del frontend

- La UI oculta acciones según `CaseFileRole`. Eso es UX, no seguridad.
- El backend (DRF) tiene permisos por objeto, querysets filtrados por
  `request.user`, y validación de rol en cada mutación.
- Si un usuario malintencionado modifica el cliente y emite una request
  que no debería poder, recibe `403`. La app trata el `403` como un
  error visible.

---

## 8. Otros riesgos y mitigaciones

- **Capturas de pantalla / multitarea**: Android puede cachear screenshots
  con tokens visibles. Si se considera necesario, agregar
  `FLAG_SECURE` a la actividad. No incluido por defecto para no romper
  flujos de soporte (capturas de QA).
- **Adb backup**: en producción se desactiva con
  `android:allowBackup="false"` (recomendado agregarlo al
  `<application>` si la política lo requiere; por defecto Flutter ya lo
  desaconseja).
- **Logging HTTP**: en `AppConfig.enableHttpLogging` (true por defecto en
  dev). Antes de compilar release, pasar
  `--dart-define=HTTP_LOGGING=false` para no imprimir bodies con
  posibles datos sensibles.
- **Deep links**: actualmente no se reciben deep links no validados; si
  en el futuro se agregan, validar el origen y nunca confiar en
  parámetros para autenticación.

---

## 9. Recomendaciones para producción

1. Backend SIEMPRE en HTTPS con cert válido.
2. Rotar `refresh_token` en cada uso (`ROTATE_REFRESH_TOKENS=True` en
   SimpleJWT) — la app ya soporta rotación.
3. Configurar tiempos cortos para `access` (5-10 min) y razonables para
   `refresh` (1-3 días).
4. Apagar logging HTTP en release.
5. Firmar la APK con keystore propio (ver `docs/BUILD_APK.md`).
6. Tener una política de revocación de refresh tokens (blacklist) en
   backend para casos de pérdida del dispositivo.
7. Revisar periódicamente el `proguard-rules.pro` cuando se active
   `isMinifyEnabled = true` para asegurar que las clases de modelos no
   se rompan.
8. Mantener el SDK Flutter y plugins al día; revisar el changelog de
   `flutter_secure_storage` cuando se actualice.
