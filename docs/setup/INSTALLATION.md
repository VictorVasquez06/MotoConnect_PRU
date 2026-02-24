# Guía de Instalación - MotoConnect

Esta guía te ayudará a configurar el entorno de desarrollo para MotoConnect.

## Requisitos Previos

### Software Requerido

| Software | Versión Mínima | Descarga |
|----------|----------------|----------|
| Flutter SDK | 3.7.0+ | [flutter.dev](https://flutter.dev/docs/get-started/install) |
| Dart SDK | 3.7.0+ | Incluido con Flutter |
| Git | 2.30+ | [git-scm.com](https://git-scm.com/) |
| Android Studio | 2023.1+ | [developer.android.com](https://developer.android.com/studio) |
| Xcode (macOS) | 14.0+ | App Store |
| VS Code (opcional) | 1.80+ | [code.visualstudio.com](https://code.visualstudio.com/) |

### Cuentas Requeridas

- **Supabase**: Cuenta gratuita en [supabase.com](https://supabase.com)
- **Google Cloud Platform**: Cuenta en [console.cloud.google.com](https://console.cloud.google.com)
- **GitHub**: Para clonar el repositorio

## Paso 1: Configurar Flutter

### Verificar Instalación

```bash
# Verificar que Flutter esté instalado
flutter --version

# Debería mostrar algo como:
# Flutter 3.7.0 • channel stable
# Dart 3.7.0

# Verificar dependencias del sistema
flutter doctor
```

### Resolver Problemas Comunes

```bash
# Si hay problemas con Android SDK
flutter doctor --android-licenses

# Si hay problemas con el path
# Agregar a ~/.bashrc o ~/.zshrc:
export PATH="$PATH:`pwd`/flutter/bin"
```

## Paso 2: Clonar el Repositorio

```bash
# Clonar el repositorio
git clone https://github.com/tu-usuario/motoconnect.git

# Navegar al directorio
cd motoconnect

# Verificar la rama
git branch
# Debería mostrar: * MotoConnectV2
```

## Paso 3: Instalar Dependencias

```bash
# Instalar todas las dependencias de Flutter
flutter pub get

# Verificar que no haya errores
flutter analyze
```

### Dependencias Principales

El proyecto utiliza las siguientes dependencias clave (definidas en `pubspec.yaml`):

```yaml
dependencies:
  flutter_bloc: ^8.1.3          # Gestión de estado con BLoC
  equatable: ^2.0.5             # Comparación de objetos
  supabase_flutter: ^2.9.0      # Backend y autenticación
  google_sign_in: ^6.2.1        # Login con Google
  google_maps_flutter: ^2.12.0  # Mapas de Google
  google_place: ^0.4.7          # API de Places
  geolocator: ^11.0.0           # Geolocalización
  permission_handler: ^11.0.0   # Manejo de permisos
  flutter_polyline_points: ^1.0.0 # Rutas en mapa
  geocoding: ^4.0.0             # Geocodificación
  image_picker: ^1.0.7          # Selector de imágenes
  video_player: ^2.9.2          # Reproductor de video
  flutter_tts: ^4.2.0           # Texto a voz
  url_launcher: ^6.3.1          # Abrir URLs
  shared_preferences: ^2.2.2    # Almacenamiento local
  flutter_secure_storage: ^9.0.0 # Almacenamiento seguro
  dartz: ^0.10.1                # Programación funcional
  http: ^0.13.6                 # Peticiones HTTP
  uuid: ^4.5.1                  # Generación de UUIDs
  intl: ^0.20.2                 # Internacionalización
```

## Paso 4: Configurar Supabase

Ver [SUPABASE_SETUP.md](./SUPABASE_SETUP.md) para instrucciones detalladas.

### Resumen Rápido

1. Crear proyecto en [supabase.com](https://supabase.com)
2. Obtener URL y Anon Key del proyecto
3. Configurar en `lib/core/constants/api_constants.dart`:

```dart
static const String supabaseUrl = 'https://TU_PROYECTO.supabase.co';
static const String supabaseAnonKey = 'TU_ANON_KEY';
```

4. Ejecutar scripts SQL para crear tablas
5. Configurar Storage buckets

## Paso 5: Configurar Google Cloud

Ver [GOOGLE_CLOUD_SETUP.md](./GOOGLE_CLOUD_SETUP.md) para instrucciones detalladas.

### Resumen Rápido

1. Crear proyecto en Google Cloud Console
2. Habilitar APIs:
   - Maps SDK for Android
   - Maps SDK for iOS
   - Directions API
   - Places API
   - Geocoding API
3. Crear API Key
4. Configurar en `lib/core/constants/api_constants.dart`:

```dart
static const String googleMapsApiKey = 'TU_API_KEY';
```

5. Configurar OAuth 2.0 para Google Sign-In
6. Agregar Web Client ID en `lib/core/config/supabase_config.dart`

## Paso 6: Configuración por Plataforma

### Android

1. Configurar `android/app/src/main/AndroidManifest.xml`:

```xml
<manifest>
    <!-- Permisos requeridos -->
    <uses-permission android:name="android.permission.INTERNET"/>
    <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>
    <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>
    <uses-permission android:name="android.permission.ACCESS_BACKGROUND_LOCATION"/>
    <uses-permission android:name="android.permission.CAMERA"/>

    <application>
        <!-- Google Maps API Key -->
        <meta-data
            android:name="com.google.android.geo.API_KEY"
            android:value="TU_GOOGLE_MAPS_API_KEY"/>
    </application>
</manifest>
```

2. Configurar `android/app/build.gradle`:

```gradle
android {
    compileSdkVersion 34

    defaultConfig {
        minSdkVersion 21
        targetSdkVersion 34
    }
}
```

### iOS

1. Configurar `ios/Runner/Info.plist`:

```xml
<dict>
    <!-- Permisos de ubicación -->
    <key>NSLocationWhenInUseUsageDescription</key>
    <string>MotoConnect necesita acceso a tu ubicación para mostrar rutas y navegación.</string>
    <key>NSLocationAlwaysUsageDescription</key>
    <string>MotoConnect necesita acceso a tu ubicación para navegación en segundo plano.</string>

    <!-- Permiso de cámara -->
    <key>NSCameraUsageDescription</key>
    <string>MotoConnect necesita acceso a la cámara para tomar fotos.</string>

    <!-- Permiso de galería -->
    <key>NSPhotoLibraryUsageDescription</key>
    <string>MotoConnect necesita acceso a tu galería para seleccionar fotos.</string>

    <!-- Google Maps API Key -->
    <key>GMSApiKey</key>
    <string>TU_GOOGLE_MAPS_API_KEY</string>
</dict>
```

2. Configurar `ios/Runner/AppDelegate.swift`:

```swift
import GoogleMaps

@UIApplicationMain
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GMSServices.provideAPIKey("TU_GOOGLE_MAPS_API_KEY")
    GeneratedPluginRegistrant.register(with: self)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
```

## Paso 7: Ejecutar la Aplicación

### En Emulador/Simulador

```bash
# Listar dispositivos disponibles
flutter devices

# Ejecutar en dispositivo específico
flutter run -d <device_id>

# Ejecutar en Android
flutter run -d android

# Ejecutar en iOS Simulator
flutter run -d ios
```

### En Dispositivo Físico

#### Android
1. Habilitar "Opciones de desarrollador" en el dispositivo
2. Activar "Depuración USB"
3. Conectar el dispositivo por USB
4. Ejecutar `flutter run`

#### iOS
1. Conectar el dispositivo por USB
2. Confiar en el equipo en el dispositivo
3. Configurar el equipo de desarrollo en Xcode
4. Ejecutar `flutter run`

## Paso 8: Verificar Instalación

### Lista de Verificación

- [ ] Flutter doctor sin errores críticos
- [ ] Dependencias instaladas (`flutter pub get`)
- [ ] Supabase configurado y conectado
- [ ] Google Maps API Key configurada
- [ ] Permisos configurados en ambas plataformas
- [ ] Aplicación ejecuta sin errores

### Prueba Básica

1. Iniciar la aplicación
2. Verificar que aparezca la pantalla Splash
3. Intentar registrar un usuario
4. Verificar que el mapa cargue correctamente
5. Verificar que la ubicación funcione

## Solución de Problemas Comunes

### Error: "Gradle build failed"

```bash
cd android
./gradlew clean
cd ..
flutter clean
flutter pub get
flutter run
```

### Error: "CocoaPods not installed"

```bash
sudo gem install cocoapods
cd ios
pod install
cd ..
flutter run
```

### Error: "Google Maps no muestra"

1. Verificar que la API Key esté correctamente configurada
2. Verificar que las APIs estén habilitadas en Google Cloud Console
3. Verificar restricciones de la API Key

### Error: "Supabase connection failed"

1. Verificar URL y Anon Key
2. Verificar conexión a internet
3. Verificar que el proyecto Supabase esté activo

## Estructura de Archivos de Configuración

```
motoconnect/
├── android/
│   └── app/
│       └── src/
│           └── main/
│               └── AndroidManifest.xml    # Permisos y API Key Android
├── ios/
│   └── Runner/
│       ├── Info.plist                     # Permisos iOS
│       └── AppDelegate.swift              # Inicialización Google Maps
├── lib/
│   └── core/
│       ├── config/
│       │   └── supabase_config.dart       # Config Supabase
│       └── constants/
│           └── api_constants.dart         # API Keys y constantes
└── pubspec.yaml                           # Dependencias
```

## Siguiente Paso

Una vez completada la instalación, consulta:
- [Variables de Entorno](./ENVIRONMENT.md) para configuración avanzada
- [Arquitectura](../architecture/ARCHITECTURE.md) para entender el proyecto
- [Guía de Contribución](../CONTRIBUTING.md) para empezar a desarrollar

---

*Si encuentras problemas durante la instalación, por favor crea un issue en el repositorio.*
