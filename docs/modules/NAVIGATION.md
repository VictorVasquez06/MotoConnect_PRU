# Módulo de Navegación Turn-by-Turn - MotoConnect

## Descripción

El módulo de navegación proporciona guía turn-by-turn en tiempo real para motociclistas, con instrucciones de voz, seguimiento GPS y recálculo automático de ruta.

## Características

- Navegación turn-by-turn en tiempo real
- Instrucciones de voz en español
- Seguimiento GPS continuo
- Recálculo automático de ruta
- Pausar/reanudar navegación
- Resumen al finalizar
- Indicador de próxima maniobra

## Arquitectura

```
┌──────────────────────────────────────────────────────────────────┐
│                      PRESENTATION LAYER                           │
│  ┌──────────────────────────────────────────────────────────────┐│
│  │                   NavigationScreen                            ││
│  │  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐          ││
│  │  │ Map Widget  │  │Instructions │  │  Controls   │          ││
│  │  │             │  │  Panel      │  │   Bar       │          ││
│  │  └─────────────┘  └─────────────┘  └─────────────┘          ││
│  └──────────────────────────┬───────────────────────────────────┘│
│                             │                                     │
│  ┌──────────────────────────▼───────────────────────────────────┐│
│  │                    NavigationBloc                             ││
│  └──────────────────────────┬───────────────────────────────────┘│
└─────────────────────────────┼────────────────────────────────────┘
                              │
┌─────────────────────────────┼────────────────────────────────────┐
│                       DOMAIN LAYER                                │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐              │
│  │Start        │  │Update       │  │Recalculate  │              │
│  │Navigation   │  │Progress     │  │Route        │              │
│  └─────────────┘  └─────────────┘  └─────────────┘              │
└──────────────────────────────────────────────────────────────────┘
                              │
┌─────────────────────────────┼────────────────────────────────────┐
│                        DATA LAYER                                 │
│  ┌───────────────────────────────────────────────────────────┐   │
│  │                  NavigationRepository                      │   │
│  └───────────────────────────┬───────────────────────────────┘   │
│                              │                                    │
│  ┌──────────────┐  ┌────────▼─────────┐  ┌──────────────────┐   │
│  │Directions    │  │NavigationTracking│  │VoiceService      │   │
│  │Service       │  │Service           │  │                  │   │
│  └──────────────┘  └──────────────────┘  └──────────────────┘   │
└──────────────────────────────────────────────────────────────────┘
                              │
              ┌───────────────┼───────────────┐
              ▼               ▼               ▼
        ┌──────────┐   ┌──────────┐   ┌──────────┐
        │Google    │   │Geolocator│   │FlutterTTS│
        │Directions│   │          │   │          │
        └──────────┘   └──────────┘   └──────────┘
```

## Archivos del Módulo

### Pantalla

| Archivo | Descripción |
|---------|-------------|
| `presentation/views/navigation/navigation_screen.dart` | Pantalla de navegación activa |

### BLoC

| Archivo | Descripción |
|---------|-------------|
| `presentation/blocs/routes/navigation/navigation_bloc.dart` | Lógica de navegación |
| `presentation/blocs/routes/navigation/navigation_event.dart` | Eventos |
| `presentation/blocs/routes/navigation/navigation_state.dart` | Estados |

### Casos de Uso

| Archivo | Descripción |
|---------|-------------|
| `domain/usecases/navigation/start_navigation_usecase.dart` | Iniciar navegación |
| `domain/usecases/navigation/update_navigation_progress_usecase.dart` | Actualizar progreso |
| `domain/usecases/navigation/pause_navigation_usecase.dart` | Pausar |
| `domain/usecases/navigation/resume_navigation_usecase.dart` | Reanudar |
| `domain/usecases/navigation/end_navigation_usecase.dart` | Finalizar |
| `domain/usecases/navigation/recalculate_route_usecase.dart` | Recalcular ruta |

### Servicios

| Archivo | Descripción |
|---------|-------------|
| `data/services/navigation/google_directions_service.dart` | API de Directions |
| `data/services/navigation/navigation_tracking_service.dart` | Tracking GPS |
| `services/navigation_voice_service.dart` | Instrucciones de voz |

### Modelos

| Archivo | Descripción |
|---------|-------------|
| `data/models/navigation_session.dart` | Sesión de navegación |
| `data/models/navigation_step.dart` | Paso de navegación |
| `data/models/navigation_progress.dart` | Progreso actual |
| `data/models/directions_response.dart` | Respuesta de API |

## Modelos de Datos

### NavigationSession

```dart
class NavigationSession {
  final String id;
  final LatLng origin;
  final LatLng destination;
  final List<NavigationStep> steps;
  final List<LatLng> polylinePoints;
  final double totalDistanceMeters;
  final int totalDurationSeconds;
  final DateTime startTime;
}
```

### NavigationStep

```dart
class NavigationStep {
  final String instruction;        // "Gira a la derecha en..."
  final String? maneuver;          // "turn-right", "turn-left"
  final double distanceMeters;     // Distancia del paso
  final int durationSeconds;       // Duración del paso
  final LatLng startLocation;      // Punto de inicio
  final LatLng endLocation;        // Punto de fin
  final List<LatLng> polyline;     // Puntos del paso
}
```

### NavigationProgress

```dart
class NavigationProgress {
  final int currentStepIndex;
  final double distanceToNextStep;     // metros
  final double totalDistanceRemaining; // metros
  final int timeRemaining;             // segundos
  final LatLng currentPosition;
  final double speed;                  // km/h
  final double heading;                // grados
}
```

## Estados del NavigationBloc

```dart
abstract class NavigationState {}

class NavigationInitial extends NavigationState {}

class NavigationLoading extends NavigationState {}

class NavigationActive extends NavigationState {
  final NavigationSession session;
  final NavigationProgress progress;
  final NavigationStep currentStep;
  final NavigationStep? nextStep;
}

class NavigationPaused extends NavigationState {
  final NavigationSession session;
  final NavigationProgress progress;
}

class NavigationRecalculating extends NavigationState {
  final NavigationSession session;
}

class NavigationCompleted extends NavigationState {
  final NavigationSession session;
  final Duration totalTime;
  final double totalDistance;
}

class NavigationError extends NavigationState {
  final String message;
}
```

## Eventos del NavigationBloc

```dart
abstract class NavigationEvent {}

class StartNavigation extends NavigationEvent {
  final LatLng origin;
  final LatLng destination;
}

class UpdateLocation extends NavigationEvent {
  final LatLng position;
  final double speed;
  final double heading;
}

class PauseNavigation extends NavigationEvent {}

class ResumeNavigation extends NavigationEvent {}

class EndNavigation extends NavigationEvent {}

class RecalculateRoute extends NavigationEvent {}

class SkipToNextStep extends NavigationEvent {}
```

## Flujo de Navegación

### 1. Iniciar Navegación

```mermaid
sequenceDiagram
    participant User
    participant RouteDetail
    participant NavBloc as NavigationBloc
    participant DirService as DirectionsService
    participant TrackService as TrackingService

    User->>RouteDetail: Presiona "Iniciar Navegación"
    RouteDetail->>NavBloc: StartNavigation(origin, dest)
    NavBloc->>NavBloc: emit(Loading)
    NavBloc->>DirService: getDirections(origin, dest)
    DirService-->>NavBloc: DirectionsResponse
    NavBloc->>NavBloc: Crear NavigationSession
    NavBloc->>TrackService: startTracking()
    NavBloc->>NavBloc: emit(NavigationActive)
    NavBloc-->>User: Mostrar NavigationScreen
```

### 2. Loop de Navegación

```mermaid
sequenceDiagram
    loop Cada segundo
        participant GPS
        participant NavBloc as NavigationBloc
        participant VoiceService
        participant UI

        GPS->>NavBloc: UpdateLocation(position)
        NavBloc->>NavBloc: Calcular distancia a próximo paso
        NavBloc->>NavBloc: Verificar si está en ruta

        alt Próximo paso cercano (<100m)
            NavBloc->>VoiceService: speak(instrucción)
            VoiceService-->>User: "En 100 metros, gire a la derecha"
        end

        alt Fuera de ruta (>50m)
            NavBloc->>NavBloc: emit(Recalculating)
            NavBloc->>DirService: recalculateRoute()
            DirService-->>NavBloc: Nueva ruta
            NavBloc->>NavBloc: emit(NavigationActive)
        end

        alt Llegó al destino
            NavBloc->>NavBloc: emit(Completed)
            NavBloc->>VoiceService: speak("Ha llegado a su destino")
        end

        NavBloc->>NavBloc: emit(NavigationActive + progress)
        NavBloc->>UI: Actualizar mapa y paneles
    end
```

## Servicio de Voz

### NavigationVoiceService

```dart
class NavigationVoiceService {
  final FlutterTts _tts = FlutterTts();

  Future<void> initialize() async {
    await _tts.setLanguage('es-MX');
    await _tts.setSpeechRate(0.5);
    await _tts.setVolume(1.0);
    await _tts.setPitch(1.0);
  }

  Future<void> speak(String text) async {
    await _tts.speak(text);
  }

  Future<void> stop() async {
    await _tts.stop();
  }
}
```

### Instrucciones de Voz

| Distancia | Instrucción |
|-----------|-------------|
| 500m | "En 500 metros, [maniobra]" |
| 200m | "En 200 metros, [maniobra]" |
| 100m | "En 100 metros, [maniobra]" |
| 30m | "[Maniobra] ahora" |
| Destino | "Ha llegado a su destino" |

### Maniobras Soportadas

| Maneuver | Instrucción en Español |
|----------|----------------------|
| `turn-left` | "Gire a la izquierda" |
| `turn-right` | "Gire a la derecha" |
| `turn-slight-left` | "Gire ligeramente a la izquierda" |
| `turn-slight-right` | "Gire ligeramente a la derecha" |
| `turn-sharp-left` | "Gire fuertemente a la izquierda" |
| `turn-sharp-right` | "Gire fuertemente a la derecha" |
| `uturn-left` | "Dé la vuelta" |
| `uturn-right` | "Dé la vuelta" |
| `straight` | "Continúe recto" |
| `merge` | "Incorpórese" |
| `ramp-left` | "Tome la rampa a la izquierda" |
| `ramp-right` | "Tome la rampa a la derecha" |
| `roundabout` | "Entre a la glorieta" |

## Tracking GPS

### NavigationTrackingService

```dart
class NavigationTrackingService {
  StreamSubscription<Position>? _positionStream;

  Future<void> startTracking({
    required Function(Position) onLocationUpdate,
  }) async {
    _positionStream = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10, // metros
      ),
    ).listen(onLocationUpdate);
  }

  Future<void> stopTracking() async {
    await _positionStream?.cancel();
    _positionStream = null;
  }

  Future<Position> getCurrentLocation() async {
    return await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );
  }
}
```

## UI de Navegación

### Panel de Instrucciones

```dart
Container(
  padding: EdgeInsets.all(16),
  color: Colors.black87,
  child: Column(
    children: [
      // Icono de maniobra
      Icon(
        _getManeuverIcon(currentStep.maneuver),
        size: 48,
        color: Colors.white,
      ),
      // Distancia al próximo paso
      Text(
        _formatDistance(progress.distanceToNextStep),
        style: TextStyle(fontSize: 32, color: Colors.white),
      ),
      // Instrucción
      Text(
        currentStep.instruction,
        style: TextStyle(fontSize: 18, color: Colors.white70),
      ),
    ],
  ),
)
```

### Barra de Progreso

```dart
Container(
  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
  child: Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      // Tiempo restante
      Text('${_formatDuration(progress.timeRemaining)}'),
      // Distancia restante
      Text('${_formatDistance(progress.totalDistanceRemaining)}'),
      // Velocidad actual
      Text('${progress.speed.toStringAsFixed(0)} km/h'),
    ],
  ),
)
```

### Controles

```dart
Row(
  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
  children: [
    // Pausar/Reanudar
    IconButton(
      icon: Icon(isPaused ? Icons.play_arrow : Icons.pause),
      onPressed: () {
        if (isPaused) {
          bloc.add(ResumeNavigation());
        } else {
          bloc.add(PauseNavigation());
        }
      },
    ),
    // Recalcular
    IconButton(
      icon: Icon(Icons.refresh),
      onPressed: () => bloc.add(RecalculateRoute()),
    ),
    // Finalizar
    IconButton(
      icon: Icon(Icons.stop),
      onPressed: () => _showEndNavigationDialog(),
    ),
  ],
)
```

## Resumen de Navegación

Al finalizar, se muestra un diálogo con:

```dart
NavigationSummaryDialog(
  totalDistance: session.totalDistanceMeters / 1000, // km
  totalTime: DateTime.now().difference(session.startTime),
  onSaveRoute: () {
    // Guardar ruta en historial
  },
  onDiscard: () {
    Navigator.pop(context);
  },
)
```

## Permisos Requeridos

### Android

```xml
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>
<uses-permission android:name="android.permission.ACCESS_BACKGROUND_LOCATION"/>
```

### iOS

```xml
<key>NSLocationWhenInUseUsageDescription</key>
<string>MotoConnect necesita acceso a tu ubicación para navegación.</string>
<key>NSLocationAlwaysUsageDescription</key>
<string>MotoConnect necesita acceso a tu ubicación para navegación en segundo plano.</string>
```

## Uso del Módulo

### Iniciar Navegación

```dart
Navigator.push(
  context,
  MaterialPageRoute(
    builder: (context) => BlocProvider(
      create: (_) => NavigationBloc()
        ..add(StartNavigation(
          origin: currentLocation,
          destination: selectedDestination,
        )),
      child: NavigationScreen(),
    ),
  ),
);
```

### Escuchar Estado

```dart
BlocListener<NavigationBloc, NavigationState>(
  listener: (context, state) {
    if (state is NavigationCompleted) {
      _showSummaryDialog(state.session, state.totalTime);
    }
    if (state is NavigationError) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(state.message)),
      );
    }
  },
)
```

---

*Ver también: [ROUTES.md](./ROUTES.md) para planificación de rutas*
*Ver también: [GOOGLE_APIS.md](../api/GOOGLE_APIS.md) para Directions API*
