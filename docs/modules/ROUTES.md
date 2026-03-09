# Módulo de Rutas

## Descripción

Permite a los usuarios crear, visualizar y gestionar rutas de motocicleta. Las rutas se almacenan como arrays de coordenadas GPS y pueden incluir puntos de interés, tipo de vía y calificación escénica.

---

## Archivos

| Archivo | Rol |
|---------|-----|
| `lib/presentation/views/routes/rutas_screen.dart` | Mapa principal con rutas disponibles |
| `lib/presentation/views/routes/saved_routes_screen.dart` | Rutas guardadas del usuario |
| `lib/presentation/views/routes/create_route_screen.dart` | Formulario para crear ruta |
| `lib/presentation/views/routes/route_detail_screen.dart` | Detalle de una ruta |
| `lib/presentation/views/routes/map_picker_screen.dart` | Selector de ubicación en el mapa |
| `lib/presentation/blocs/routes/routes_bloc.dart` | Estado de rutas disponibles |
| `lib/presentation/blocs/routes/saved_routes/saved_routes_bloc.dart` | Estado de rutas guardadas |
| `lib/data/models/route_model.dart` | Modelo de ruta |
| `lib/data/repositories/route_repository.dart` | Repositorio |
| `lib/data/services/api/route_api_service.dart` | Servicio Supabase |
| `lib/domain/usecases/routes/` | Get, GetSaved, Save, Delete |

---

## Modelo `RouteModel`

```dart
class RouteModel {
  final String id;                          // NOT NULL
  final String userId;                      // NOT NULL
  final String nombreRuta;                  // NOT NULL
  final String? descripcionRuta;
  final DateTime fecha;                     // NOT NULL (alias: createdAt)
  final List<LatLng> puntos;               // NOT NULL — trazado completo
  final double? distanciaKm;
  final int? duracionMinutos;
  final String? imagenUrl;
  final String? startPoint;
  final String? endPoint;
  final String? roadType;                   // tipo_via
  final int? scenicValue;                   // valor_paisajistico 1-5
  final List<Map<String, dynamic>>? waypoints; // puntos_interes

  // Getters de conveniencia
  String get name => nombreRuta;
  String? get description => descripcionRuta;
  double? get distance => distanciaKm;
  DateTime get createdAt => fecha;
}
```

---

## Tabla `rutas_realizadas`

Ver esquema completo en [`api/SUPABASE_SCHEMA.md`](../api/SUPABASE_SCHEMA.md).

Campos importantes:
- `puntos` — JSONB con array `[{lat, lng}, ...]` que traza la ruta
- `puntos_interes` — JSONB con paradas o lugares de interés
- `estado` — `activa` / `archivada` / `borrador`
- `tipo_via` — carretera, montaña, ciudad, etc.
- `valor_paisajistico` — calificación 1-5

---

## Casos de Uso

### `GetRoutesUseCase`
- `getAllRoutes()` — todas las rutas públicas
- `getRoutesByUser(userId)` — rutas de un usuario
- Ordena por `createdAt` descendente (más recientes primero)

### `GetSavedRoutesUseCase`
- `execute({userId, limit, offset})` — rutas guardadas con paginación
- `getCreatedRoutes()` — rutas creadas por el usuario
- `getFavoriteRoutes()` — rutas de otros usuarios guardadas
- `searchSaved(query)` — búsqueda por nombre en las guardadas
- Ordena por: `createdAt` (default), `name`, `distance`, `rating`

### `SaveRouteUseCase`
- Valida que los puntos GPS no estén vacíos
- Inserta en `rutas_realizadas`

### `DeleteRouteUseCase`
- `deleteOwnRoute(routeId)` — elimina si el usuario es el creador
- `removeFromFavorites(routeId)` — desguarda sin eliminar
- `deactivateRoute(routeId)` — soft delete (cambia `estado` a `inactive`)

---

## MapPickerScreen

Pantalla de selección de ubicación en el mapa. Acepta argumentos opcionales:
- `initialPosition` — `LatLng` inicial del mapa
- `initialSearchQuery` — texto pre-cargado en el buscador

Retorna al hacer `Navigator.pop(context, latLng)` con la ubicación seleccionada.

```dart
final LatLng? result = await Navigator.pushNamed(
  context,
  '/map-picker',
  arguments: {
    'initialPosition': LatLng(4.65, -74.08),
    'initialSearchQuery': 'Bogotá',
  },
);
```
