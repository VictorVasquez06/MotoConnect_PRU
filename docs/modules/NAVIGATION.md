# Módulo de Navegación Turn-by-Turn

## Descripción

Proporciona guía turn-by-turn en tiempo real dentro de una sesión grupal. Calcula la ruta con Google Directions API, presenta instrucciones paso a paso con voz, detecta desvíos y recalcula automáticamente.

---

## Archivos

| Archivo | Rol |
|---------|-----|
| `lib/presentation/views/navigation/navigation_screen.dart` | Pantalla principal de navegación |
| `lib/presentation/blocs/routes/navigation/navigation_bloc.dart` | Estado de navegación |
| `lib/presentation/widgets/navigation/navigation_panel.dart` | Panel con instrucción actual |
| `lib/presentation/widgets/navigation/navigation_summary_dialog.dart` | Resumen al finalizar |
| `lib/data/services/navigation/google_directions_service.dart` | Llama Directions API |
| `lib/data/services/navigation/navigation_tracking_service.dart` | Calcula progreso/desvíos |
| `lib/data/models/navigation_session.dart` | Sesión de navegación |
| `lib/data/models/navigation_step.dart` | Instrucción individual |
| `lib/data/models/navigation_progress.dart` | Progreso actual |
| `lib/data/repositories/navigation_repository.dart` | Repositorio |
| `lib/services/navigation_voice_service.dart` | Text-to-speech con flutter_tts |
| `lib/domain/usecases/navigation/` | Start, Update, Pause, Resume, End, Recalculate |

---

## Tablas Involucradas

| Tabla | Uso |
|-------|-----|
| `sesiones_navegacion` | Sesión con ruta calculada (steps + polyline) |
| `progreso_navegacion_tiempo_real` | Progreso instantáneo del usuario |

---

## Modelo `NavigationSession`

```dart
class NavigationSession {
  final String id;
  final String userId;
  final String? sesionGrupalId;    // Sesión grupal a la que pertenece
  final LatLng origen;
  final LatLng destino;
  final String? destinoNombre;
  final List<NavigationStep> steps; // Instrucciones
  final List<LatLng> polyline;      // Polilínea para dibujar en mapa
  final double distanciaTotalMetros;
  final int duracionTotalSegundos;
  final String estado;              // 'planning' | 'active' | 'completed' | 'cancelled'
  final int pasoActual;
  final double distanciaRecorridaMetros;
}
```

## Modelo `NavigationStep`

```dart
class NavigationStep {
  final String instruction;    // Texto HTML de la instrucción
  final String maneuver;       // 'turn-left', 'turn-right', 'straight', etc.
  final double distanceMeters;
  final int durationSeconds;
  final LatLng startLocation;
  final LatLng endLocation;
}
```

---

## Flujo de Navegación

```
Usuario inicia navegación en MapaCompartidoScreen
    │
    ▼
StartNavigationUseCase.execute(origen, destino)
    ├── GoogleDirectionsService.getDirections(origen, destino)
    │       → Directions API → parsea steps + polyline
    │
    └── NavigationRepository.createSession(data)
            → INSERT sesiones_navegacion

NavigationBloc emite NavigationActive
    │
    ▼
NavigationScreen muestra:
    ├── Mapa con polilínea y marcador de posición
    ├── NavigationPanel con instrucción actual
    └── ETA y distancia restante

GPS actualiza posición (LocationTrackingService)
    │
    ▼
UpdateNavigationProgressUseCase
    ├── NavigationTrackingService.calculateProgress(position, steps)
    │       → Determina paso actual
    │       → Detecta si hay desvío (distancia > umbral)
    │       → Calcula ETA dinámico
    │
    ├── Si hay desvío → RecalculateRouteUseCase
    │       → Nueva llamada a Directions API desde posición actual
    │
    └── UPSERT progreso_navegacion_tiempo_real

Voz → NavigationVoiceService.speak(step.instruction)
    → flutter_tts

Usuario finaliza → EndNavigationUseCase
    → UPDATE sesiones_navegacion (estado='completed', fecha_fin=NOW())
    → NavigationSummaryDialog (distancia, tiempo, pasos)
```

---

## Casos de Uso

| Use Case | Descripción |
|----------|-------------|
| `StartNavigationUseCase` | Calcula ruta y crea sesión en BD |
| `UpdateNavigationProgressUseCase` | Actualiza paso actual, detecta desvíos, actualiza BD |
| `RecalculateRouteUseCase` | Nueva ruta desde posición actual |
| `PauseNavigationUseCase` | Pausa — detiene actualizaciones de progreso |
| `ResumeNavigationUseCase` | Reanuda desde el paso actual |
| `EndNavigationUseCase` | Finaliza sesión en BD y retorna estadísticas |

---

## NavigationTrackingService

Lógica pura de tracking (sin Flutter, testeable de forma aislada):

- **Detección de paso actual:** calcula la distancia perpendicular del usuario a cada segmento de la polilínea y determina en qué paso está.
- **Detección de desvío:** si la distancia al segmento más cercano supera un umbral (ej. 50m), se considera desvío.
- **ETA dinámico:** basado en velocidad GPS actual y distancia restante.
- **Alerta de proximidad:** avisa con voz cuando quedan pocos metros para el próximo giro.

Usa `dart:math` (`min`, `max`, `pow`) para cálculos geométricos.
