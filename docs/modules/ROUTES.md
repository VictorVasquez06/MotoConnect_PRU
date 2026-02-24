# Módulo de Rutas - MotoConnect

## Descripción

El módulo de rutas permite a los usuarios planificar, guardar y gestionar sus rutas de motocicleta. Incluye funcionalidades de creación de rutas, visualización en mapa, historial y favoritos.

## Características

- Planificación de rutas con origen y destino
- Búsqueda de lugares con Google Places
- Visualización de ruta en mapa
- Cálculo de distancia y tiempo estimado
- Guardado de rutas realizadas
- Marcado de rutas favoritas
- Historial de rutas

## Arquitectura

```
┌──────────────────────────────────────────────────────────────────┐
│                      PRESENTATION LAYER                           │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐              │
│  │ RutasScreen │  │SavedRoutes  │  │RouteDetail  │              │
│  │             │  │Screen       │  │Screen       │              │
│  └──────┬──────┘  └──────┬──────┘  └──────┬──────┘              │
│         │                │                │                       │
│  ┌──────▼──────┐  ┌──────▼──────┐        │                       │
│  │ RoutesBloc  │  │SavedRoutes  │        │                       │
│  │             │  │Bloc         │        │                       │
│  └──────┬──────┘  └──────┬──────┘        │                       │
└─────────┼────────────────┼───────────────┼───────────────────────┘
          │                │               │
          ▼                ▼               ▼
┌──────────────────────────────────────────────────────────────────┐
│                       DOMAIN LAYER                                │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐              │
│  │GetRoutes    │  │SaveRoute    │  │DeleteRoute  │              │
│  │UseCase      │  │UseCase      │  │UseCase      │              │
│  └─────────────┘  └─────────────┘  └─────────────┘              │
└──────────────────────────────────────────────────────────────────┘
          │
          ▼
┌──────────────────────────────────────────────────────────────────┐
│                        DATA LAYER                                 │
│  ┌─────────────────────────────────────────────────────────────┐ │
│  │                    RouteRepository                           │ │
│  └──────────────────────────┬──────────────────────────────────┘ │
│                             │                                     │
│  ┌──────────────────────────▼──────────────────────────────────┐ │
│  │                    RouteApiService                           │ │
│  └──────────────────────────┬──────────────────────────────────┘ │
└─────────────────────────────┼────────────────────────────────────┘
                              ▼
                    ┌─────────────────────┐
                    │  Supabase Database  │
                    └─────────────────────┘
```

## Archivos del Módulo

### Pantallas (Views)

| Archivo | Descripción |
|---------|-------------|
| `presentation/views/routes/rutas_screen.dart` | Pantalla principal de rutas con mapa |
| `presentation/views/routes/saved_routes_screen.dart` | Lista de rutas guardadas |
| `presentation/views/routes/route_detail_screen.dart` | Detalle de una ruta |
| `presentation/views/routes/create_route_screen.dart` | Crear nueva ruta |
| `presentation/views/routes/map_picker_screen.dart` | Selector de ubicación en mapa |

### BLoCs

| Archivo | Descripción |
|---------|-------------|
| `presentation/blocs/routes/routes_bloc.dart` | Gestión de rutas activas |
| `presentation/blocs/routes/routes_event.dart` | Eventos del RoutesBloc |
| `presentation/blocs/routes/routes_state.dart` | Estados del RoutesBloc |
| `presentation/blocs/routes/saved_routes/saved_routes_bloc.dart` | Rutas guardadas |

### Casos de Uso

| Archivo | Descripción |
|---------|-------------|
| `domain/usecases/routes/get_routes_usecase.dart` | Obtener rutas |
| `domain/usecases/routes/get_saved_routes_usecase.dart` | Obtener rutas guardadas |
| `domain/usecases/routes/save_route_usecase.dart` | Guardar ruta |
| `domain/usecases/routes/delete_route_usecase.dart` | Eliminar ruta |

### Repositorio y Servicio

| Archivo | Descripción |
|---------|-------------|
| `data/repositories/route_repository.dart` | Abstracción de rutas |
| `data/services/api/route_api_service.dart` | Comunicación con Supabase |

### Modelo

| Archivo | Descripción |
|---------|-------------|
| `data/models/route_model.dart` | Modelo de ruta |

## Modelo de Datos

```dart
class RouteModel {
  final String id;
  final String usuarioId;
  final String nombreRuta;
  final String? descripcion;
  final double origenLat;
  final double origenLng;
  final String? origenNombre;
  final double destinoLat;
  final double destinoLng;
  final String? destinoNombre;
  final double? distanciaKm;
  final int? duracionMinutos;
  final String? polyline;
  final DateTime fecha;
  final bool esFavorita;
  final String tipo;
}
```

## Flujos de Usuario

### 1. Planificar Nueva Ruta

```mermaid
sequenceDiagram
    participant User
    participant RutasScreen
    participant MapPicker
    participant DirectionsAPI
    participant RoutesBloc

    User->>RutasScreen: Abre pantalla de rutas
    RutasScreen->>RutasScreen: Obtener ubicación actual (origen)
    User->>RutasScreen: Busca/selecciona destino
    RutasScreen->>MapPicker: Abrir selector de ubicación
    User->>MapPicker: Selecciona punto en mapa
    MapPicker-->>RutasScreen: LatLng destino
    RutasScreen->>DirectionsAPI: getDirections(origen, destino)
    DirectionsAPI-->>RutasScreen: DirectionsResponse
    RutasScreen->>RutasScreen: Dibujar polyline en mapa
    RutasScreen->>RutasScreen: Mostrar distancia y tiempo
    User->>RutasScreen: Confirma ruta
    RutasScreen->>RoutesBloc: StartNavigation
```

### 2. Guardar Ruta

```mermaid
sequenceDiagram
    participant User
    participant NavigationScreen
    participant RoutesBloc
    participant RouteRepository
    participant Supabase

    User->>NavigationScreen: Finaliza navegación
    NavigationScreen->>User: Muestra resumen
    User->>NavigationScreen: Presiona "Guardar"
    NavigationScreen->>RoutesBloc: SaveRoute(routeData)
    RoutesBloc->>RouteRepository: createRoute(data)
    RouteRepository->>Supabase: insert(rutas_realizadas)
    Supabase-->>RouteRepository: RouteModel
    RouteRepository-->>RoutesBloc: Success
    NavigationScreen-->>User: "Ruta guardada"
```

### 3. Ver Rutas Guardadas

```mermaid
sequenceDiagram
    participant User
    participant SavedRoutesScreen
    participant SavedRoutesBloc
    participant RouteRepository
    participant Supabase

    User->>SavedRoutesScreen: Abre rutas guardadas
    SavedRoutesScreen->>SavedRoutesBloc: LoadSavedRoutes
    SavedRoutesBloc->>RouteRepository: getUserRoutes(userId)
    RouteRepository->>Supabase: select from rutas_realizadas
    Supabase-->>RouteRepository: List<RouteModel>
    RouteRepository-->>SavedRoutesBloc: routes
    SavedRoutesBloc->>SavedRoutesBloc: emit(Loaded)
    SavedRoutesScreen-->>User: Mostrar lista de rutas
```

## Funcionalidades de Mapa

### Configuración de GoogleMap

```dart
GoogleMap(
  initialCameraPosition: CameraPosition(
    target: _currentLocation,
    zoom: 14,
  ),
  onMapCreated: (controller) {
    _mapController = controller;
  },
  markers: _markers,
  polylines: _polylines,
  myLocationEnabled: true,
  myLocationButtonEnabled: true,
  zoomControlsEnabled: true,
  mapType: MapType.normal,
  onTap: (LatLng position) {
    // Seleccionar punto en mapa
  },
)
```

### Dibujar Ruta en Mapa

```dart
final polyline = Polyline(
  polylineId: PolylineId('route'),
  points: routePoints,  // List<LatLng>
  color: Colors.orange,
  width: 5,
);

setState(() {
  _polylines.add(polyline);
});
```

### Agregar Marcadores

```dart
final originMarker = Marker(
  markerId: MarkerId('origin'),
  position: origin,
  icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
  infoWindow: InfoWindow(title: 'Origen'),
);

final destinationMarker = Marker(
  markerId: MarkerId('destination'),
  position: destination,
  icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
  infoWindow: InfoWindow(title: 'Destino'),
);
```

## Búsqueda de Lugares

### Implementación con Google Places

```dart
import 'package:google_place/google_place.dart';

final googlePlace = GooglePlace(apiKey);

// Autocomplete
Future<List<AutocompletePrediction>> search(String query) async {
  final result = await googlePlace.autocomplete.get(
    query,
    language: 'es',
    components: [Component(Component.country, 'mx')],
  );
  return result?.predictions ?? [];
}

// Obtener coordenadas de un lugar
Future<LatLng?> getPlaceLocation(String placeId) async {
  final details = await googlePlace.details.get(placeId);
  if (details?.result?.geometry?.location != null) {
    return LatLng(
      details!.result!.geometry!.location!.lat!,
      details!.result!.geometry!.location!.lng!,
    );
  }
  return null;
}
```

## Estados del RoutesBloc

```dart
abstract class RoutesState {}

class RoutesInitial extends RoutesState {}

class RoutesLoading extends RoutesState {}

class RoutesLoaded extends RoutesState {
  final List<RouteModel> routes;
}

class RouteCalculated extends RoutesState {
  final DirectionsResponse directions;
  final List<LatLng> polylinePoints;
  final double distanceKm;
  final int durationMinutes;
}

class RoutesError extends RoutesState {
  final String message;
}
```

## Eventos del RoutesBloc

```dart
abstract class RoutesEvent {}

class LoadRoutes extends RoutesEvent {}

class CalculateRoute extends RoutesEvent {
  final LatLng origin;
  final LatLng destination;
}

class SaveRoute extends RoutesEvent {
  final RouteModel route;
}

class DeleteRoute extends RoutesEvent {
  final String routeId;
}

class ToggleFavorite extends RoutesEvent {
  final String routeId;
}
```

## Uso del Módulo

### Calcular Ruta

```dart
context.read<RoutesBloc>().add(CalculateRoute(
  origin: currentLocation,
  destination: selectedDestination,
));
```

### Guardar Ruta

```dart
final route = RouteModel(
  usuarioId: currentUser.id,
  nombreRuta: 'Mi ruta',
  origenLat: origin.latitude,
  origenLng: origin.longitude,
  destinoLat: destination.latitude,
  destinoLng: destination.longitude,
  distanciaKm: distancia,
  duracionMinutos: duracion,
  polyline: encodedPolyline,
);

context.read<RoutesBloc>().add(SaveRoute(route));
```

### Escuchar Cambios

```dart
BlocBuilder<RoutesBloc, RoutesState>(
  builder: (context, state) {
    if (state is RoutesLoading) {
      return CircularProgressIndicator();
    }
    if (state is RouteCalculated) {
      return RoutePreview(
        polyline: state.polylinePoints,
        distance: state.distanceKm,
        duration: state.durationMinutes,
      );
    }
    return Container();
  },
)
```

## Widgets Relacionados

### LocationSearchField

Widget de búsqueda de ubicaciones con autocompletado:

```dart
LocationSearchField(
  hintText: 'Buscar destino',
  onPlaceSelected: (prediction) async {
    final location = await getPlaceLocation(prediction.placeId);
    // Usar location
  },
)
```

### MapPickerScreen

Pantalla para seleccionar ubicación en mapa:

```dart
Navigator.pushNamed(
  context,
  '/map-picker',
  arguments: {
    'initialPosition': currentLocation,
    'initialSearchQuery': 'CDMX',
  },
).then((result) {
  if (result != null) {
    final selectedLocation = result as LatLng;
    // Usar selectedLocation
  }
});
```

## Tabla de Base de Datos

```sql
CREATE TABLE rutas_realizadas (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    usuario_id UUID NOT NULL REFERENCES usuarios(id),
    nombre_ruta TEXT NOT NULL,
    descripcion TEXT,
    origen_lat DOUBLE PRECISION NOT NULL,
    origen_lng DOUBLE PRECISION NOT NULL,
    origen_nombre TEXT,
    destino_lat DOUBLE PRECISION NOT NULL,
    destino_lng DOUBLE PRECISION NOT NULL,
    destino_nombre TEXT,
    distancia_km DOUBLE PRECISION,
    duracion_minutos INTEGER,
    polyline TEXT,
    fecha TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    es_favorita BOOLEAN DEFAULT FALSE,
    tipo TEXT DEFAULT 'normal'
);
```

## Rutas de Navegación

| Ruta | Pantalla | Parámetros |
|------|----------|------------|
| `/rutas` | RutasScreen | `rutaInicial?` (Map) |
| `/rutas-recomendadas` | SavedRoutesScreen | - |
| `/map-picker` | MapPickerScreen | `initialPosition?`, `initialSearchQuery?` |

---

*Ver también: [NAVIGATION.md](./NAVIGATION.md) para navegación turn-by-turn*
