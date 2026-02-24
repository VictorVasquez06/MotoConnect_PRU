# Variables de Entorno - MotoConnect

Este documento describe todas las variables de configuración necesarias para MotoConnect.

## Visión General

MotoConnect utiliza constantes en código en lugar de archivos `.env` para simplificar la configuración. Las credenciales se encuentran centralizadas en dos archivos principales:

- `lib/core/constants/api_constants.dart` - Constantes de API
- `lib/core/config/supabase_config.dart` - Configuración de Supabase

## Variables de Configuración

### Supabase

| Variable | Ubicación | Descripción |
|----------|-----------|-------------|
| `supabaseUrl` | `api_constants.dart` | URL del proyecto Supabase |
| `supabaseAnonKey` | `api_constants.dart` | Clave anónima (pública) |

**Ejemplo**:
```dart
// lib/core/constants/api_constants.dart
static const String supabaseUrl = 'https://xxxxx.supabase.co';
static const String supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...';
```

### Google Cloud

| Variable | Ubicación | Descripción |
|----------|-----------|-------------|
| `googleMapsApiKey` | `api_constants.dart` | API Key de Google Maps |
| `googleWebClientId` | `supabase_config.dart` | Client ID OAuth 2.0 para Google Sign-In |

**Ejemplo**:
```dart
// lib/core/constants/api_constants.dart
static const String googleMapsApiKey = 'AIzaSy...';

// lib/core/config/supabase_config.dart
static const String googleWebClientId = '123456789-xxx.apps.googleusercontent.com';
```

## Configuración por Plataforma

### Android

**`android/app/src/main/AndroidManifest.xml`**:
```xml
<application>
    <meta-data
        android:name="com.google.android.geo.API_KEY"
        android:value="TU_GOOGLE_MAPS_API_KEY"/>
</application>
```

### iOS

**`ios/Runner/AppDelegate.swift`**:
```swift
GMSServices.provideAPIKey("TU_GOOGLE_MAPS_API_KEY")
```

## Archivo de Ejemplo (.env.example)

Aunque MotoConnect no usa archivos `.env`, aquí hay un ejemplo de cómo serían las variables si decidieras implementarlo:

```bash
# Supabase
SUPABASE_URL=https://xxxxx.supabase.co
SUPABASE_ANON_KEY=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...

# Google Cloud
GOOGLE_MAPS_API_KEY=AIzaSy...
GOOGLE_WEB_CLIENT_ID=123456789-xxx.apps.googleusercontent.com

# Opcional - Para diferentes entornos
ENVIRONMENT=development
DEBUG_MODE=true
```

## Implementar Variables de Entorno (Opcional)

Si prefieres usar variables de entorno en lugar de constantes:

### 1. Agregar dependencia

```yaml
# pubspec.yaml
dependencies:
  flutter_dotenv: ^5.1.0
```

### 2. Crear archivo .env

```bash
# .env
SUPABASE_URL=https://xxxxx.supabase.co
SUPABASE_ANON_KEY=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...
GOOGLE_MAPS_API_KEY=AIzaSy...
```

### 3. Agregar a assets

```yaml
# pubspec.yaml
flutter:
  assets:
    - .env
```

### 4. Cargar en main.dart

```dart
import 'package:flutter_dotenv/flutter_dotenv.dart';

Future<void> main() async {
  await dotenv.load(fileName: ".env");

  await SupabaseConfig.initialize(
    url: dotenv.env['SUPABASE_URL']!,
    anonKey: dotenv.env['SUPABASE_ANON_KEY']!,
  );

  runApp(const MotoConnectApp());
}
```

### 5. Agregar .env a .gitignore

```gitignore
# .gitignore
.env
.env.local
.env.*.local
```

## Entornos Múltiples

Para manejar diferentes entornos (desarrollo, staging, producción):

### Opción 1: Múltiples archivos de constantes

```dart
// lib/core/constants/api_constants_dev.dart
class ApiConstants {
  static const String supabaseUrl = 'https://dev-project.supabase.co';
  // ...
}

// lib/core/constants/api_constants_prod.dart
class ApiConstants {
  static const String supabaseUrl = 'https://prod-project.supabase.co';
  // ...
}
```

### Opción 2: Flavor de Flutter

```bash
# Desarrollo
flutter run --flavor development

# Producción
flutter run --flavor production
```

### Opción 3: Múltiples archivos .env

```bash
.env.development
.env.staging
.env.production
```

```dart
// main.dart
void main() async {
  const flavor = String.fromEnvironment('FLAVOR', defaultValue: 'development');
  await dotenv.load(fileName: '.env.$flavor');
  // ...
}
```

## Constantes Adicionales

### Timeouts

```dart
// lib/core/constants/api_constants.dart
static const int apiTimeout = 30;        // segundos
static const int uploadTimeout = 60;     // segundos
```

### Límites

```dart
static const int maxPostContentLength = 1000;
static const int maxCommentLength = 500;
static const int postsPerPage = 10;
static const int commentsPerPage = 20;
```

### Nombres de Tablas

```dart
static const String usersTable = 'usuarios';
static const String eventsTable = 'eventos';
static const String routesTable = 'rutas_realizadas';
static const String talleresTable = 'talleres';
static const String postsTable = 'comentarios_comunidad';
static const String eventParticipantsTable = 'participantes_eventos';
static const String reactionsTable = 'reacciones_comunidad';
static const String likesTable = 'likes';
static const String commentsTable = 'comentarios';
```

### Buckets de Storage

```dart
static const String postsBucket = 'posts';
static const String avatarsBucket = 'avatars';
static const String eventsBucket = 'eventos';
```

## Seguridad

### Claves que NO deben exponerse

- `supabaseServiceRoleKey` - Solo para backend
- `googleClientSecret` - Solo en Supabase Dashboard
- Cualquier clave con permisos administrativos

### Claves seguras para el cliente

- `supabaseAnonKey` - Diseñada para uso público
- `googleMapsApiKey` - Con restricciones apropiadas
- `googleWebClientId` - Solo identifica la app

### Mejores Prácticas

1. **Nunca commits credenciales sensibles** a Git
2. **Usa restricciones de API** en Google Cloud
3. **Configura RLS** en Supabase para proteger datos
4. **Rota API keys** periódicamente
5. **Usa diferentes keys** para desarrollo y producción

## Lista de Verificación

- [ ] Supabase URL configurada
- [ ] Supabase Anon Key configurada
- [ ] Google Maps API Key configurada
- [ ] Google Web Client ID configurado
- [ ] API Key configurada en AndroidManifest.xml
- [ ] API Key configurada en AppDelegate.swift
- [ ] Archivos sensibles en .gitignore

---

*Volver a [INSTALLATION.md](./INSTALLATION.md)*
