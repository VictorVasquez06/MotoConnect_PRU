# Guía de Despliegue - MotoConnect

Esta guía describe el proceso de build y despliegue de MotoConnect para diferentes plataformas.

## Preparación General

### Verificar Configuración

```bash
# Verificar Flutter
flutter doctor

# Verificar dependencias
flutter pub get

# Analizar código
flutter analyze

# Ejecutar tests
flutter test
```

### Variables de Producción

Antes del build, asegúrate de:

1. Actualizar credenciales de producción en `api_constants.dart`
2. Verificar API Keys con restricciones correctas
3. Confirmar URLs de Supabase de producción

---

## Android

### Requisitos

- Android Studio instalado
- JDK 11 o superior
- Android SDK (API level 21+)
- Keystore para firma

### Crear Keystore

```bash
keytool -genkey -v -keystore ~/motoconnect-release.keystore \
  -alias motoconnect \
  -keyalg RSA \
  -keysize 2048 \
  -validity 10000
```

### Configurar Firma

`android/key.properties`:
```properties
storePassword=tu_password
keyPassword=tu_password
keyAlias=motoconnect
storeFile=/ruta/a/motoconnect-release.keystore
```

`android/app/build.gradle`:
```gradle
def keystoreProperties = new Properties()
def keystorePropertiesFile = rootProject.file('key.properties')
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(new FileInputStream(keystorePropertiesFile))
}

android {
    signingConfigs {
        release {
            keyAlias keystoreProperties['keyAlias']
            keyPassword keystoreProperties['keyPassword']
            storeFile keystoreProperties['storeFile'] ? file(keystoreProperties['storeFile']) : null
            storePassword keystoreProperties['storePassword']
        }
    }
    buildTypes {
        release {
            signingConfig signingConfigs.release
            minifyEnabled true
            proguardFiles getDefaultProguardFile('proguard-android.txt'), 'proguard-rules.pro'
        }
    }
}
```

### Build APK

```bash
# APK de release
flutter build apk --release

# APK por arquitectura (más pequeño)
flutter build apk --split-per-abi --release

# Ubicación del APK
# build/app/outputs/flutter-apk/app-release.apk
```

### Build App Bundle (Play Store)

```bash
# Bundle para Play Store
flutter build appbundle --release

# Ubicación
# build/app/outputs/bundle/release/app-release.aab
```

### Probar Release Localmente

```bash
# Instalar APK en dispositivo
flutter install --release
```

### Publicar en Play Store

1. Ir a [Google Play Console](https://play.google.com/console)
2. Crear aplicación o seleccionar existente
3. Ir a "Producción" > "Crear nueva versión"
4. Subir el archivo `.aab`
5. Completar información de la versión
6. Enviar para revisión

---

## iOS

### Requisitos

- macOS con Xcode instalado
- Cuenta de Apple Developer ($99/año)
- Certificados y perfiles de aprovisionamiento

### Configurar Xcode

1. Abrir `ios/Runner.xcworkspace` en Xcode
2. Seleccionar el target "Runner"
3. En "Signing & Capabilities":
   - Seleccionar tu Team
   - Verificar Bundle Identifier
   - Configurar "Automatically manage signing" o usar perfil manual

### Configurar Info.plist

`ios/Runner/Info.plist`:
```xml
<key>CFBundleName</key>
<string>MotoConnect</string>

<key>CFBundleDisplayName</key>
<string>MotoConnect</string>

<key>CFBundleIdentifier</key>
<string>com.tuempresa.motoconnect</string>

<key>CFBundleVersion</key>
<string>1</string>

<key>CFBundleShortVersionString</key>
<string>1.0.0</string>
```

### Build para iOS

```bash
# Build iOS release
flutter build ios --release

# Esto crea el .app en:
# build/ios/iphoneos/Runner.app
```

### Crear Archive en Xcode

1. En Xcode: Product > Archive
2. Esperar a que termine el proceso
3. En Organizer, seleccionar el archive
4. Click en "Distribute App"

### Publicar en App Store

1. En Xcode Organizer: "Distribute App" > "App Store Connect"
2. Seguir el asistente
3. Ir a [App Store Connect](https://appstoreconnect.apple.com)
4. Crear versión y subir build
5. Completar información
6. Enviar para revisión

---

## Web

### Build Web

```bash
# Build para web
flutter build web --release

# Con base URL personalizada
flutter build web --base-href "/motoconnect/"

# Ubicación
# build/web/
```

### Contenido del Build

```
build/web/
├── index.html
├── main.dart.js
├── flutter.js
├── manifest.json
├── favicon.png
├── icons/
│   ├── Icon-192.png
│   └── Icon-512.png
└── assets/
    └── ...
```

### Desplegar en Firebase Hosting

```bash
# Instalar Firebase CLI
npm install -g firebase-tools

# Login
firebase login

# Inicializar proyecto
firebase init hosting

# Configurar:
# - Public directory: build/web
# - Single-page app: yes

# Desplegar
firebase deploy
```

### Desplegar en Netlify

1. Crear cuenta en [Netlify](https://netlify.com)
2. Arrastrar carpeta `build/web/` al dashboard
3. O configurar deploy continuo desde Git

### Desplegar en Vercel

```bash
# Instalar Vercel CLI
npm install -g vercel

# Desplegar
cd build/web
vercel
```

---

## CI/CD con GitHub Actions

### Workflow para Android

`.github/workflows/android.yml`:
```yaml
name: Android Build

on:
  push:
    branches: [main]
  pull_request:
    branches: [main]

jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3

      - name: Setup Java
        uses: actions/setup-java@v3
        with:
          distribution: 'zulu'
          java-version: '11'

      - name: Setup Flutter
        uses: subosito/flutter-action@v2
        with:
          flutter-version: '3.7.0'
          channel: 'stable'

      - name: Get dependencies
        run: flutter pub get

      - name: Analyze
        run: flutter analyze

      - name: Test
        run: flutter test

      - name: Build APK
        run: flutter build apk --release

      - name: Upload APK
        uses: actions/upload-artifact@v3
        with:
          name: release-apk
          path: build/app/outputs/flutter-apk/app-release.apk
```

### Workflow para iOS

`.github/workflows/ios.yml`:
```yaml
name: iOS Build

on:
  push:
    branches: [main]

jobs:
  build:
    runs-on: macos-latest
    steps:
      - uses: actions/checkout@v3

      - name: Setup Flutter
        uses: subosito/flutter-action@v2
        with:
          flutter-version: '3.7.0'
          channel: 'stable'

      - name: Get dependencies
        run: flutter pub get

      - name: Build iOS
        run: flutter build ios --release --no-codesign
```

---

## Versionado

### Actualizar Versión

`pubspec.yaml`:
```yaml
version: 1.0.0+1
# Formato: major.minor.patch+buildNumber
```

### Convención de Versiones

| Cambio | Versión | Ejemplo |
|--------|---------|---------|
| Bug fixes | Patch | 1.0.1 |
| Nuevas features | Minor | 1.1.0 |
| Breaking changes | Major | 2.0.0 |

---

## Checklist Pre-Release

### General
- [ ] Código analizado sin errores
- [ ] Tests pasando
- [ ] Versión actualizada en pubspec.yaml
- [ ] Changelog actualizado

### Credenciales
- [ ] API Keys de producción configuradas
- [ ] URLs de Supabase de producción
- [ ] Restricciones de API Keys correctas

### Android
- [ ] Keystore configurado
- [ ] Ícono de la app correcto
- [ ] Permisos necesarios en AndroidManifest
- [ ] ProGuard rules configuradas

### iOS
- [ ] Certificados válidos
- [ ] Perfiles de aprovisionamiento actualizados
- [ ] Info.plist completo
- [ ] Íconos de todas las resoluciones

### Web
- [ ] Meta tags configurados
- [ ] Favicon actualizado
- [ ] PWA manifest correcto

---

## Troubleshooting

### Android: Error de firma
```bash
# Verificar keystore
keytool -list -v -keystore ~/motoconnect-release.keystore
```

### iOS: Provisioning error
1. Regenerar certificados en Apple Developer Portal
2. Descargar nuevos perfiles
3. Limpiar y reconstruir: `flutter clean && flutter build ios`

### Web: CORS errors
- Verificar configuración de Supabase
- Agregar dominio a allowed origins

---

*Ver también: [INSTALLATION.md](../setup/INSTALLATION.md)*
