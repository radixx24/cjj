# Compilación de la APK Android

Pasos detallados para compilar, firmar y distribuir la APK de la app
**CJJ Notificaciones**.

---

## 1. Comandos para desarrollo

```bash
cd mobile
flutter pub get
flutter devices

# Apuntando a backend local en emulador:
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api

# Apuntando a backend público (HTTPS):
flutter run --dart-define=API_BASE_URL=https://backend.midominio.com/api
```

Hot reload: `r`. Hot restart: `R`. Salir: `q`.

---

## 2. APK debug

Para pruebas internas y QA. Sin minificación, firmada con la `debug.keystore`
estándar de Flutter (no apta para producción).

```bash
flutter build apk --debug \
  --dart-define=API_BASE_URL=https://backend.midominio.com/api
```

Salida: `build/app/outputs/flutter-apk/app-debug.apk`.

Instalación manual:

```bash
adb install -r build/app/outputs/flutter-apk/app-debug.apk
```

---

## 3. APK release

### 3.1 Generar keystore (una sola vez)

```bash
keytool -genkey -v \
  -keystore ~/cjj-release.jks \
  -keyalg RSA -keysize 2048 -validity 10000 \
  -alias cjj
```

Guarde la contraseña en un gestor; **no** la commitee.

### 3.2 `android/key.properties` (no versionado)

Crear el archivo `mobile/android/key.properties` con:

```properties
storePassword=********
keyPassword=********
keyAlias=cjj
storeFile=/home/usuario/cjj-release.jks
```

Está ignorado por `.gitignore`.

### 3.3 Conectar el signing en `app/build.gradle.kts`

Reemplace el bloque `release` actual por:

```kotlin
import java.util.Properties
import java.io.FileInputStream

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {
    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties["keyAlias"] as String
            keyPassword = keystoreProperties["keyPassword"] as String
            storeFile = file(keystoreProperties["storeFile"] as String)
            storePassword = keystoreProperties["storePassword"] as String
        }
    }
    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
            isMinifyEnabled = true
            isShrinkResources = true
        }
    }
}
```

### 3.4 Compilar

```bash
flutter build apk --release \
  --dart-define=API_BASE_URL=https://backend.midominio.com/api
```

Salida: `build/app/outputs/flutter-apk/app-release.apk`.

Para split por ABI (APKs más pequeñas):

```bash
flutter build apk --release --split-per-abi \
  --dart-define=API_BASE_URL=https://backend.midominio.com/api
```

---

## 4. Configuración Android

### 4.1 `applicationId` y `namespace`

`android/app/build.gradle.kts`:

```kotlin
namespace = "com.cjj.notifications"
applicationId = "com.cjj.notifications"
```

Cambie ambos si necesita publicar bajo otro paquete (debe ser único en
Play Store).

### 4.2 Cambiar el nombre de la app

`android/app/src/main/AndroidManifest.xml`:

```xml
<application
    android:label="CJJ Notificaciones"
    ...>
```

### 4.3 Cambiar el ícono

Use el plugin `flutter_launcher_icons`:

```yaml
dev_dependencies:
  flutter_launcher_icons: ^0.13.1

flutter_launcher_icons:
  android: true
  image_path: "assets/icon.png"
  min_sdk_android: 23
```

```bash
flutter pub run flutter_launcher_icons
```

Esto regenera `mipmap-*/ic_launcher.png` automáticamente.

### 4.4 Permisos de internet

Ya está declarado en `AndroidManifest.xml`:

```xml
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.ACCESS_NETWORK_STATE"/>
```

`android:usesCleartextTraffic="false"` ya está activado para forzar HTTPS
en producción. Si necesita HTTP en pruebas internas (por ejemplo IP local
desde un dispositivo físico), use una **network security configuration**
exclusiva para debug, no toque `cleartextTraffic` global.

---

## 5. Problemas comunes

| Problema | Causa | Solución |
|---|---|---|
| `Cleartext HTTP traffic not permitted` | App release apuntando a `http://...` | Use HTTPS o configure `network_security_config` solo en debug. |
| `Failed to connect to /10.0.2.2:8000` | Está en dispositivo físico, no en emulador | Use la IP local del PC. |
| `flutter pub get` cuelga | Proxy/registry de pub | `export PUB_HOSTED_URL=https://pub.flutter-io.cn` solo si está en China; en otro caso revise red. |
| `Gradle exception java.util.NoSuchElementException` | `local.properties` sin `flutter.sdk` | Regenere con `flutter create .` o agréguelo a mano. |
| `Execution failed for task ':app:compileReleaseKotlin'` JDK | JDK 8/11 con AGP 8 | Use JDK 17. |
| `Could not find keystore` en release | Path equivocado en `key.properties` | Use ruta absoluta. |
| APK release crashea al iniciar | `API_BASE_URL` no inyectada | Asegúrese de pasar `--dart-define=...` también en `flutter build`. |
| Login devuelve 400 cuando todo parece ok | Backend espera `email` en vez de `username` | Ajustar `AuthRepository.login(...)` al contrato real. |
