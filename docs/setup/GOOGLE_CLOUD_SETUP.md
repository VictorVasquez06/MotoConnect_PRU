# Configuración de Google Cloud - MotoConnect

Esta guía detalla cómo configurar Google Cloud Platform para MotoConnect.

## Paso 1: Crear Proyecto en Google Cloud

1. Ve a [Google Cloud Console](https://console.cloud.google.com)
2. Crea un nuevo proyecto:
   - Haz clic en el selector de proyectos (arriba)
   - Clic en "New Project"
   - **Project name**: MotoConnect
   - Clic en "Create"
3. Espera a que se cree y selecciónalo

## Paso 2: Habilitar APIs

Ve a **APIs & Services** > **Library** y habilita las siguientes APIs:

### APIs Requeridas

| API | Propósito |
|-----|-----------|
| Maps SDK for Android | Mapas en Android |
| Maps SDK for iOS | Mapas en iOS |
| Directions API | Cálculo de rutas |
| Places API | Búsqueda de lugares |
| Geocoding API | Conversión coordenadas/direcciones |

### Cómo Habilitar

1. Busca cada API por nombre
2. Haz clic en la API
3. Clic en "Enable"

## Paso 3: Crear API Key

1. Ve a **APIs & Services** > **Credentials**
2. Clic en **+ CREATE CREDENTIALS** > **API key**
3. Se creará una API key (cópiala)
4. Clic en "Edit API key" para configurar restricciones

### Configurar Restricciones (Recomendado)

#### Para Android:

1. En "Application restrictions", selecciona **Android apps**
2. Clic en **+ ADD AN ITEM**
3. Ingresa:
   - **Package name**: `com.example.motoconnect`
   - **SHA-1 certificate fingerprint**: (ver abajo cómo obtenerlo)

#### Para iOS:

1. En "Application restrictions", selecciona **iOS apps**
2. Clic en **+ ADD AN ITEM**
3. Ingresa el **Bundle ID**: `com.example.motoconnect`

#### Restricción de APIs:

1. En "API restrictions", selecciona **Restrict key**
2. Marca las APIs que usarás:
   - Maps SDK for Android
   - Maps SDK for iOS
   - Directions API
   - Places API
   - Geocoding API

### Obtener SHA-1 Fingerprint (Android)

```bash
# Debug key
keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android

# Release key
keytool -list -v -keystore /path/to/your/release.keystore -alias your-alias
```

Busca la línea que dice `SHA1:` y copia el valor.

## Paso 4: Configurar OAuth 2.0 (Para Google Sign-In)

1. Ve a **APIs & Services** > **Credentials**
2. Clic en **+ CREATE CREDENTIALS** > **OAuth client ID**
3. Si es primera vez, configura la pantalla de consentimiento:
   - User Type: **External**
   - App name: **MotoConnect**
   - User support email: tu email
   - Developer contact: tu email
   - Guardar

### Crear OAuth Client ID para Web

1. Clic en **+ CREATE CREDENTIALS** > **OAuth client ID**
2. Application type: **Web application**
3. Name: **MotoConnect Web**
4. Authorized JavaScript origins:
   - `https://TU_PROYECTO.supabase.co`
5. Authorized redirect URIs:
   - `https://TU_PROYECTO.supabase.co/auth/v1/callback`
6. Clic en "Create"
7. **Guarda el Client ID** - Lo necesitarás en Supabase y en la app

### Crear OAuth Client ID para Android

1. Clic en **+ CREATE CREDENTIALS** > **OAuth client ID**
2. Application type: **Android**
3. Name: **MotoConnect Android**
4. Package name: `com.example.motoconnect`
5. SHA-1: (el fingerprint obtenido antes)
6. Clic en "Create"

### Crear OAuth Client ID para iOS

1. Clic en **+ CREATE CREDENTIALS** > **OAuth client ID**
2. Application type: **iOS**
3. Name: **MotoConnect iOS**
4. Bundle ID: `com.example.motoconnect`
5. Clic en "Create"

## Paso 5: Configurar en el Proyecto

### API Key para Maps

**`lib/core/constants/api_constants.dart`**:
```dart
static const String googleMapsApiKey = 'TU_API_KEY';
```

### Web Client ID para Google Sign-In

**`lib/core/config/supabase_config.dart`**:
```dart
static const String googleWebClientId =
    'xxxxx-xxxxxxxxxxxxxxxxxxxxxxxx.apps.googleusercontent.com';
```

### Configuración Android

**`android/app/src/main/AndroidManifest.xml`**:
```xml
<application>
    <!-- Google Maps API Key -->
    <meta-data
        android:name="com.google.android.geo.API_KEY"
        android:value="TU_API_KEY"/>
</application>
```

### Configuración iOS

**`ios/Runner/AppDelegate.swift`**:
```swift
import GoogleMaps

@UIApplicationMain
class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GMSServices.provideAPIKey("TU_API_KEY")
    GeneratedPluginRegistrant.register(with: self)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
```

**`ios/Runner/Info.plist`** (si usas Places API):
```xml
<key>GMSApiKey</key>
<string>TU_API_KEY</string>
```

## Paso 6: Configurar Google Sign-In en Supabase

1. Ve a tu proyecto en Supabase
2. Ve a **Authentication** > **Providers** > **Google**
3. Habilita el provider
4. Ingresa:
   - **Client ID**: El Web Client ID que creaste
   - **Client Secret**: El secret del Web OAuth client
5. Guarda

## Paso 7: Configurar Billing (Importante)

Google Maps Platform requiere una cuenta de facturación:

1. Ve a **Billing** en Google Cloud Console
2. Crea una cuenta de facturación o vincula una existente
3. Vincula el proyecto a la cuenta de facturación

### Crédito Gratuito

Google ofrece $200/mes de crédito gratuito que cubre:
- ~28,000 cargas de mapa/mes
- ~40,000 llamadas a Directions API/mes
- ~70,000 llamadas a Places Autocomplete/mes

### Configurar Alertas de Presupuesto

1. Ve a **Billing** > **Budgets & alerts**
2. Clic en **CREATE BUDGET**
3. Configura alertas para no exceder el crédito gratuito

## Paso 8: Verificar Configuración

### Verificar API Key

```bash
# Test Directions API
curl "https://maps.googleapis.com/maps/api/directions/json?origin=19.4326,-99.1332&destination=19.0234,-98.6289&key=TU_API_KEY"

# Test Geocoding API
curl "https://maps.googleapis.com/maps/api/geocode/json?latlng=19.4326,-99.1332&key=TU_API_KEY"
```

### Verificar en la App

```dart
// En cualquier parte de la app
import 'package:http/http.dart' as http;

Future<void> testApiKey() async {
  final url = Uri.parse(
    'https://maps.googleapis.com/maps/api/directions/json?'
    'origin=19.4326,-99.1332&destination=19.0234,-98.6289'
    '&key=${ApiConstants.googleMapsApiKey}'
  );

  final response = await http.get(url);
  print('Status: ${response.statusCode}');
  print('Body: ${response.body}');
}
```

## Solución de Problemas

### Error: "This API key is not authorized"

**Causa**: Restricciones de API key incorrectas

**Solución**:
1. Ve a la API key en Google Cloud Console
2. Verifica que las APIs correctas estén permitidas
3. Verifica package name/bundle ID
4. Para Android, verifica SHA-1 fingerprint

### Error: "Billing not enabled"

**Causa**: Proyecto sin cuenta de facturación

**Solución**:
1. Ve a Billing
2. Crea/vincula cuenta de facturación
3. Las APIs empezarán a funcionar

### Error: "API not enabled"

**Causa**: API específica no habilitada

**Solución**:
1. Ve a APIs & Services > Library
2. Busca y habilita la API faltante

### Mapa no carga (pantalla gris)

**Causas posibles**:
1. API key no configurada en AndroidManifest.xml o AppDelegate.swift
2. Maps SDK no habilitado
3. Restricciones de API key incorrectas

**Verificar**:
1. Logs de la app para errores de Google Maps
2. Que la API key esté correctamente configurada
3. Que Maps SDK esté habilitado

### Google Sign-In falla

**Causas posibles**:
1. Web Client ID incorrecto
2. OAuth consent screen no configurado
3. Redirect URI incorrecto en Supabase

**Verificar**:
1. El Web Client ID (NO el Android/iOS Client ID)
2. Que el redirect URI en Google coincida con Supabase

## Resumen de IDs Necesarios

| ID | Dónde obtenerlo | Dónde usarlo |
|----|-----------------|--------------|
| API Key | Credentials | ApiConstants, AndroidManifest, AppDelegate |
| Web Client ID | OAuth 2.0 (Web) | SupabaseConfig, Supabase Dashboard |
| Android Client ID | OAuth 2.0 (Android) | Solo para referencia |
| iOS Client ID | OAuth 2.0 (iOS) | Solo para referencia |

## Cuotas y Límites

### Límites Gratuitos Mensuales

| API | Límite | Costo después |
|-----|--------|---------------|
| Maps SDK (cargas) | 28,000 | $7.00/1000 |
| Directions API | 40,000 | $5.00/1000 |
| Places Autocomplete | 70,000 | $2.83/1000 |
| Places Details | ~11,700 | $17.00/1000 |
| Geocoding | 40,000 | $5.00/1000 |

### Monitorear Uso

1. Ve a **APIs & Services** > **Dashboard**
2. Selecciona una API
3. Ve la pestaña "Quotas" para límites
4. Ve la pestaña "Metrics" para uso

---

*Siguiente paso: [ENVIRONMENT.md](./ENVIRONMENT.md)*
