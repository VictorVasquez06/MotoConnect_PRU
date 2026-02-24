# Integración con Google APIs

Este documento describe la integración de MotoConnect con las APIs de Google Cloud Platform.

## APIs Utilizadas

| API | Propósito |
|-----|-----------|
| Maps SDK for Android/iOS | Renderizado de mapas |
| Directions API | Cálculo de rutas y navegación |
| Places API | Búsqueda de lugares |
| Geocoding API | Conversión coordenadas ↔ direcciones |
| OAuth 2.0 | Autenticación con Google |

## Configuración

### API Key

La API Key se configura en `lib/core/constants/api_constants.dart`:

```dart
class ApiConstants {
  static const String googleMapsApiKey = 'TU_API_KEY';
}
```

### Restricciones Recomendadas

En Google Cloud Console, configurar restricciones:

**Android**:
- Restricción de aplicación: Android apps
- Package name: `com.example.motoconnect`
- SHA-1 fingerprint: (obtener con `keytool`)

**iOS**:
- Restricción de aplicación: iOS apps
- Bundle ID: `com.example.motoconnect`

**APIs permitidas**:
- Maps SDK for Android
- Maps SDK for iOS
- Directions API
- Places API
- Geocoding API

---

## 1. Google Maps SDK

### Descripción

Renderiza mapas interactivos en la aplicación.

### Dependencia

```yaml
dependencies:
  google_maps_flutter: ^2.12.0
```

### Configuración Android

`android/app/src/main/AndroidManifest.xml`:
```xml
<application>
    <meta-data
        android:name="com.google.android.geo.API_KEY"
        android:value="TU_API_KEY"/>
</application>
```

### Configuración iOS

`ios/Runner/AppDelegate.swift`:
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

### Uso en la Aplicación

```dart
import 'package:google_maps_flutter/google_maps_flutter.dart';

// Widget de mapa
GoogleMap(
  initialCameraPosition: CameraPosition(
    target: LatLng(19.4326, -99.1332), // CDMX
    zoom: 14,
  ),
  onMapCreated: (GoogleMapController controller) {
    _mapController = controller;
  },
  markers: _markers,
  polylines: _polylines,
  myLocationEnabled: true,
  myLocationButtonEnabled: true,
  mapType: MapType.normal,
)
```

### Archivos Relacionados

- `lib/presentation/views/routes/rutas_screen.dart`
- `lib/presentation/views/navigation/navigation_screen.dart`
- `lib/presentation/views/grupos/mapa_compartido_screen.dart`
- `lib/presentation/views/routes/map_picker_screen.dart`

---

## 2. Directions API

### Descripción

Calcula rutas entre puntos con instrucciones de navegación turn-by-turn.

### Endpoint

```
https://maps.googleapis.com/maps/api/directions/json
```

### Servicio de Implementación

**Archivo**: `lib/data/services/navigation/google_directions_service.dart`

### Parámetros de Petición

| Parámetro | Tipo | Descripción |
|-----------|------|-------------|
| `origin` | String | Coordenadas de origen (lat,lng) |
| `destination` | String | Coordenadas de destino (lat,lng) |
| `mode` | String | Modo: driving, walking, bicycling, transit |
| `waypoints` | String | Puntos intermedios (opcional) |
| `alternatives` | Boolean | Incluir rutas alternativas |
| `avoid` | String | Evitar: tolls, highways, ferries |
| `language` | String | Idioma de instrucciones (es) |
| `key` | String | API Key |

### Ejemplo de Petición

```dart
Future<DirectionsResponse> getDirections({
  required LatLng origin,
  required LatLng destination,
  List<LatLng>? waypoints,
  String mode = 'driving',
  bool alternatives = false,
  bool avoidTolls = false,
  bool avoidHighways = false,
}) async {
  final params = <String, String>{
    'origin': '${origin.latitude},${origin.longitude}',
    'destination': '${destination.latitude},${destination.longitude}',
    'mode': mode,
    'alternatives': alternatives.toString(),
    'key': apiKey,
    'language': 'es',
  };

  if (waypoints != null && waypoints.isNotEmpty) {
    params['waypoints'] = waypoints
        .map((wp) => '${wp.latitude},${wp.longitude}')
        .join('|');
  }

  final avoid = <String>[];
  if (avoidTolls) avoid.add('tolls');
  if (avoidHighways) avoid.add('highways');
  if (avoid.isNotEmpty) {
    params['avoid'] = avoid.join('|');
  }

  final uri = Uri.parse(_baseUrl).replace(queryParameters: params);
  final response = await _httpClient.get(uri);

  if (response.statusCode == 200) {
    return DirectionsResponse.fromJson(jsonDecode(response.body));
  }
  throw Exception('Error HTTP ${response.statusCode}');
}
```

### Estructura de Respuesta

```json
{
  "status": "OK",
  "routes": [
    {
      "overview_polyline": {
        "points": "encodedPolylineString..."
      },
      "bounds": {
        "northeast": {"lat": 19.45, "lng": -99.10},
        "southwest": {"lat": 19.40, "lng": -99.15}
      },
      "legs": [
        {
          "distance": {"text": "5.2 km", "value": 5200},
          "duration": {"text": "15 mins", "value": 900},
          "start_address": "Origen",
          "end_address": "Destino",
          "steps": [
            {
              "distance": {"text": "200 m", "value": 200},
              "duration": {"text": "1 min", "value": 60},
              "start_location": {"lat": 19.42, "lng": -99.13},
              "end_location": {"lat": 19.43, "lng": -99.13},
              "html_instructions": "Dirígete al <b>norte</b>",
              "maneuver": "turn-right",
              "polyline": {"points": "stepPolyline..."}
            }
          ]
        }
      ]
    }
  ]
}
```

### Modelos de Datos

**DirectionsResponse** (`lib/data/models/directions_response.dart`):
```dart
class DirectionsResponse {
  final String status;
  final String? errorMessage;
  final List<DirectionsRoute> routes;

  bool get isSuccess => status == 'OK';
  DirectionsRoute? get primaryRoute => routes.isNotEmpty ? routes.first : null;
}
```

**NavigationStep** (`lib/data/models/navigation_step.dart`):
```dart
class NavigationStep {
  final String instruction;      // Instrucción en texto
  final String? maneuver;        // Tipo de maniobra
  final double distanceMeters;   // Distancia en metros
  final int durationSeconds;     // Duración en segundos
  final LatLng startLocation;    // Punto de inicio
  final LatLng endLocation;      // Punto de fin
  final List<LatLng> polyline;   // Puntos del paso
}
```

### Decodificación de Polyline

El servicio incluye decodificación del algoritmo de Google:

```dart
List<LatLng> decodePolyline(String encoded) {
  if (encoded.isEmpty) return [];

  final points = <LatLng>[];
  int index = 0;
  int lat = 0;
  int lng = 0;

  while (index < encoded.length) {
    int b, shift = 0, result = 0;

    // Decodificar latitud
    do {
      b = encoded.codeUnitAt(index++) - 63;
      result |= (b & 0x1f) << shift;
      shift += 5;
    } while (b >= 0x20);
    lat += ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));

    // Decodificar longitud
    shift = 0; result = 0;
    do {
      b = encoded.codeUnitAt(index++) - 63;
      result |= (b & 0x1f) << shift;
      shift += 5;
    } while (b >= 0x20);
    lng += ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));

    points.add(LatLng(lat / 1E5, lng / 1E5));
  }

  return points;
}
```

---

## 3. Places API

### Descripción

Búsqueda de lugares, autocompletado y detalles.

### Dependencia

```yaml
dependencies:
  google_place: ^0.4.7
```

### Uso en la Aplicación

**Archivo**: `lib/presentation/widgets/location_search_field.dart`

```dart
import 'package:google_place/google_place.dart';

final googlePlace = GooglePlace(ApiConstants.googleMapsApiKey);

// Autocomplete
Future<List<AutocompletePrediction>> searchPlaces(String query) async {
  final result = await googlePlace.autocomplete.get(
    query,
    language: 'es',
    components: [Component(Component.country, 'mx')],
  );
  return result?.predictions ?? [];
}

// Obtener detalles
Future<DetailsResult?> getPlaceDetails(String placeId) async {
  final result = await googlePlace.details.get(
    placeId,
    fields: 'geometry,formatted_address,name',
  );
  return result?.result;
}
```

### Pantallas que Usan Places API

- `MapPickerScreen` - Selección de ubicación con búsqueda
- `CreateEventScreen` - Buscar ubicación del evento
- `CreateRouteScreen` - Buscar origen y destino

---

## 4. Geocoding API

### Descripción

Convierte coordenadas a direcciones (reverse geocoding) y viceversa.

### Dependencia

```yaml
dependencies:
  geocoding: ^4.0.0
```

### Uso en la Aplicación

```dart
import 'package:geocoding/geocoding.dart';

// Coordenadas → Dirección
Future<String> getAddressFromCoordinates(double lat, double lng) async {
  try {
    List<Placemark> placemarks = await placemarkFromCoordinates(lat, lng);
    if (placemarks.isNotEmpty) {
      final place = placemarks.first;
      return '${place.street}, ${place.locality}, ${place.country}';
    }
  } catch (e) {
    print('Error de geocoding: $e');
  }
  return 'Ubicación desconocida';
}

// Dirección → Coordenadas
Future<LatLng?> getCoordinatesFromAddress(String address) async {
  try {
    List<Location> locations = await locationFromAddress(address);
    if (locations.isNotEmpty) {
      return LatLng(locations.first.latitude, locations.first.longitude);
    }
  } catch (e) {
    print('Error de geocoding: $e');
  }
  return null;
}
```

---

## 5. Google Sign-In (OAuth 2.0)

### Descripción

Autenticación de usuarios con cuenta de Google.

### Dependencia

```yaml
dependencies:
  google_sign_in: ^6.2.1
```

### Configuración

**Web Client ID** en `lib/core/config/supabase_config.dart`:
```dart
static const String googleWebClientId =
    'xxxxx-xxxxxxxxxxxxxxxxxxxxxxxx.apps.googleusercontent.com';
```

### Implementación

**Archivo**: `lib/data/services/api/auth_api_service.dart`

```dart
Future<UserModel> signInWithGoogle() async {
  // 1. Configurar Google Sign In
  final GoogleSignIn googleSignIn = GoogleSignIn(
    serverClientId: SupabaseConfig.googleWebClientId,
    scopes: ['email', 'profile'],
  );

  // 2. Realizar sign in
  final GoogleSignInAccount? googleUser = await googleSignIn.signIn();
  if (googleUser == null) {
    throw AuthException('Inicio de sesión cancelado');
  }

  // 3. Obtener tokens
  final GoogleSignInAuthentication googleAuth =
      await googleUser.authentication;
  final accessToken = googleAuth.accessToken;
  final idToken = googleAuth.idToken;

  if (accessToken == null || idToken == null) {
    throw AuthException('Error al obtener tokens de Google');
  }

  // 4. Autenticar con Supabase
  final response = await _supabase.auth.signInWithIdToken(
    provider: OAuthProvider.google,
    idToken: idToken,
    accessToken: accessToken,
  );

  if (response.user == null) {
    throw AuthException('Error al iniciar sesión con Google');
  }

  // 5. Crear/actualizar perfil en BD
  await _supabase.from('usuarios').upsert({
    'id': response.user!.id,
    'correo': response.user!.email ?? '',
    'nombre': response.user!.userMetadata?['full_name'] ?? '',
  });

  return UserModel(
    id: response.user!.id,
    email: response.user!.email ?? '',
    nombre: response.user!.userMetadata?['full_name'] ?? '',
  );
}
```

---

## Manejo de Errores

### Códigos de Estado de Directions API

| Estado | Descripción |
|--------|-------------|
| `OK` | Éxito |
| `NOT_FOUND` | Origen o destino no encontrado |
| `ZERO_RESULTS` | Sin rutas disponibles |
| `MAX_ROUTE_LENGTH_EXCEEDED` | Ruta muy larga |
| `INVALID_REQUEST` | Petición inválida |
| `OVER_DAILY_LIMIT` | Límite diario excedido |
| `OVER_QUERY_LIMIT` | Límite de consultas excedido |
| `REQUEST_DENIED` | API Key inválida o restringida |
| `UNKNOWN_ERROR` | Error del servidor |

### Ejemplo de Manejo

```dart
try {
  final response = await directionsService.getDirections(
    origin: currentLocation,
    destination: destination,
  );

  if (!response.isSuccess) {
    switch (response.status) {
      case 'ZERO_RESULTS':
        throw Exception('No se encontró una ruta disponible');
      case 'OVER_QUERY_LIMIT':
        throw Exception('Límite de consultas excedido. Intenta más tarde');
      default:
        throw Exception('Error: ${response.status}');
    }
  }

  // Procesar ruta exitosa
} catch (e) {
  // Manejar error de red u otros
  print('Error de navegación: $e');
}
```

---

## Costos y Límites

### Precios (aproximados)

| API | Costo por 1,000 peticiones |
|-----|---------------------------|
| Maps SDK | Gratis (hasta 28,000 cargas/mes) |
| Directions API | $5.00 |
| Places API - Autocomplete | $2.83 |
| Places API - Details | $17.00 |
| Geocoding API | $5.00 |

### Crédito Gratuito

Google Cloud ofrece $200/mes de crédito gratuito que cubre:
- ~40,000 llamadas a Directions API
- ~70,000 llamadas a Autocomplete
- ~40,000 llamadas a Geocoding

### Optimizaciones

1. **Cachear resultados** de geocoding
2. **Debounce** en búsquedas de autocomplete
3. **Limitar campos** en Places Details
4. **Usar SDK en lugar de API** cuando sea posible

---

## Referencias

- [Google Maps Platform Documentation](https://developers.google.com/maps/documentation)
- [Directions API Reference](https://developers.google.com/maps/documentation/directions)
- [Places API Reference](https://developers.google.com/maps/documentation/places)
- [Polyline Algorithm](https://developers.google.com/maps/documentation/utilities/polylinealgorithm)
- [Google Cloud Console](https://console.cloud.google.com)

---

*Para configuración detallada, ver [GOOGLE_CLOUD_SETUP.md](../setup/GOOGLE_CLOUD_SETUP.md)*
