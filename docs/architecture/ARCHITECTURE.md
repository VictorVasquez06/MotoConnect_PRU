# Arquitectura de MotoConnect

## Visión General

MotoConnect implementa **Clean Architecture** adaptada a Flutter con tres capas principales y BLoC como gestor de estado.

```
┌─────────────────────────────────────────┐
│           PRESENTATION LAYER            │
│  Views (Screens) · BLoCs · Widgets      │
└──────────────────┬──────────────────────┘
                   │ eventos / estados
┌──────────────────▼──────────────────────┐
│             DOMAIN LAYER                │
│           Use Cases                     │
└──────────────────┬──────────────────────┘
                   │ llamadas async
┌──────────────────▼──────────────────────┐
│              DATA LAYER                 │
│  Repositories → API Services → Supabase │
│  Models                                 │
└─────────────────────────────────────────┘
```

---

## Capa de Presentación — `lib/presentation/`

### Views (Screens)
Pantallas organizadas por módulo en `lib/presentation/views/`:

| Carpeta | Pantallas |
|---------|-----------|
| `auth/` | SplashScreen, LoginScreen, RegistroScreen |
| `home/` | HomeScreen |
| `eventos/` | EventosScreen, EventDetailScreen, CreateEventScreen |
| `rutas/` (routes) | RutasScreen, SavedRoutesScreen, CreateRouteScreen, RouteDetailScreen, MapPickerScreen |
| `talleres/` | TalleresScreen, TallerDetailScreen |
| `comunidad/` | ComunidadScreen, CreatePostScreen, PostDetailScreen |
| `grupos/` | GruposScreen, DetalleGrupoScreen, CrearGrupoScreen, EditarGrupoScreen, UnirseGrupoScreen, MapaCompartidoScreen |
| `profile/` | PerfilScreen, EditProfileScreen |
| `navigation/` | NavigationScreen |

### BLoCs
Ubicados en `lib/presentation/blocs/`. Se instancian a nivel de pantalla vía `BlocProvider`, excepto `AuthBloc` que se provee globalmente en `main.dart`.

| BLoC | Responsabilidad |
|------|-----------------|
| `AuthBloc` | Estado global de sesión (autenticado / no autenticado) |
| `LoginBloc` | Proceso de inicio de sesión |
| `HomeBloc` | Dashboard principal |
| `RoutesBloc` | Listado y creación de rutas |
| `SavedRoutesBloc` | Rutas guardadas del usuario |
| `NavigationBloc` | Navegación turn-by-turn |
| `EventsBloc` | Listado, detalle y creación de eventos |
| `CommunityBloc` | Feed de posts |
| `TalleresBloc` | Listado y detalle de talleres |
| `ProfileBloc` | Perfil de usuario |

### Widgets reutilizables
- `LocationSearchField` — campo de búsqueda de ubicaciones con Google Places
- `navigation/NavigationPanel` — panel de instrucciones turn-by-turn
- `navigation/NavigationSummaryDialog` — resumen al finalizar navegación
- `grupos/SolicitudesGrupoDialog` / `SolicitudesPendientesDialog`

---

## Capa de Dominio — `lib/domain/usecases/`

Contiene la lógica de negocio pura, sin dependencias de Flutter ni Supabase.

### Auth
- `LoginUseCase`, `RegisterUseCase`, `LogoutUseCase`, `CheckAuthStatusUseCase`

### Eventos
- `GetEventsUseCase` — lista eventos próximos con filtros opcionales
- `GetEventDetailsUseCase` — detalle enriquecido (estado, cupo, tiempo restante)
- `CreateEventUseCase` — crea evento con asociación a grupos via `evento_grupos`
- `JoinEventUseCase` — inscribirse y abandonar eventos

### Rutas
- `GetRoutesUseCase`, `GetSavedRoutesUseCase`, `SaveRouteUseCase`, `DeleteRouteUseCase`

### Navegación
- `StartNavigationUseCase`, `UpdateNavigationProgressUseCase`
- `PauseNavigationUseCase`, `ResumeNavigationUseCase`
- `EndNavigationUseCase`, `RecalculateRouteUseCase`

### Comunidad
- `GetPostsUseCase`, `CreatePostUseCase`

### Talleres
- `GetTalleresUseCase`

---

## Capa de Datos — `lib/data/`

### Modelos (`models/`)
Inmutables con constructores `const`, `fromJson`, `toJson` y `copyWith`.

| Modelo | Tabla Supabase |
|--------|----------------|
| `UserModel` | `usuarios` |
| `RouteModel` | `rutas_realizadas` |
| `EventModel` | `eventos` + `evento_grupos` |
| `EventParticipantModel` | `participantes_eventos` |
| `PostModel` | `comentarios_comunidad` |
| `TallerModel` | `talleres` |
| `GrupoRutaModel` | `grupos_ruta` |
| `MiembroGrupoModel` | `miembros_grupo` |
| `SolicitudGrupoModel` | `solicitudes_grupo` |
| `UsuarioBloqueadoGrupoModel` | `usuarios_bloqueados_grupo` |
| `SesionRutaActivaModel` | `sesiones_ruta_activa` |
| `ParticipanteSesionModel` | `participantes_sesion` |
| `RutaSesionModel` | `rutas_sesion` |
| `UbicacionTiempoRealModel` | `ubicaciones_tiempo_real` |
| `NavigationSession` | `sesiones_navegacion` |
| `NavigationStep` | campo `steps` JSONB |
| `NavigationProgress` | `progreso_navegacion_tiempo_real` |

### Repositorios (`repositories/`)
Intermediarios que exponen métodos de dominio y delegan a los servicios API. No contienen lógica de negocio.

| Repositorio | Servicio API |
|-------------|--------------|
| `AuthRepository` | `AuthApiService` |
| `UserRepository` | `UserApiService` |
| `RouteRepository` | `RouteApiService` |
| `EventRepository` | `EventApiService` |
| `PostRepository` | `PostApiService` |
| `TallerRepository` | `TallerApiService` |
| `NavigationRepository` | Navigation services |
| `GrupoRepository` | (directo a Supabase) |

### Servicios API (`services/api/`)
Hacen las llamadas directas a Supabase (`supabase.from(...).select/insert/update/delete`).

- `AuthApiService` — auth de Supabase
- `UserApiService` — CRUD usuarios
- `RouteApiService` — CRUD rutas + sesiones + navegación
- `EventApiService` — CRUD eventos + participantes + `evento_grupos`
- `PostApiService` — CRUD posts (tabla `comentarios_comunidad`)
- `TallerApiService` — CRUD talleres + búsqueda por radio (PostGIS)
- `NotificationApiService` — registro de tokens FCM

### Servicios locales (`services/local/`)
- `CacheService` — caché en memoria
- `StorageService` — `shared_preferences` + `flutter_secure_storage`

### Servicios de navegación (`services/navigation/`)
- `GoogleDirectionsService` — llama a Directions API y parsea pasos
- `NavigationTrackingService` — calcula progreso, ETA y detecta desvíos

---

## Capa Core — `lib/core/`

| Archivo | Propósito |
|---------|-----------|
| `config/supabase_config.dart` | Inicialización de Supabase |
| `constants/api_constants.dart` | URLs, API keys, nombres de tablas, buckets |
| `constants/route_constants.dart` | Rutas de navegación nombradas |
| `constants/app_constants.dart` | Constantes generales de la app |
| `theme/app_theme.dart` | Tema oscuro con color primario naranja |
| `utils/validators.dart` | Validación de formularios |
| `utils/error_handler.dart` | Manejo centralizado de errores |

---

## Servicios Globales — `lib/services/`

| Servicio | Responsabilidad |
|----------|-----------------|
| `LocationTrackingService` | GPS en primer y segundo plano (foreground service Android) |
| `NotificationService` | Firebase FCM — permisos, token, manejo de mensajes |
| `NavigationVoiceService` | Instrucciones de voz con `flutter_tts` |
| `MarkerStateManager` | Gestiona marcadores del mapa compartido |
| `StorageService` | Subida de archivos a Supabase Storage |
| `ProfileService` | Acceso rápido al perfil del usuario actual |

---

## Flujo de Datos

```
Screen/Widget
    │ add(Event)
    ▼
  BLoC
    │ useCase.call(...)
    ▼
 UseCase
    │ repository.method(...)
    ▼
Repository
    │ apiService.query(...)
    ▼
API Service
    │ supabase.from('tabla').select(...)
    ▼
 Supabase
    │ datos
    ▲
Repository → UseCase → BLoC → emit(State) → Screen rebuilds
```

---

## Patrones Importantes

- **BLoC global vs local**: Solo `AuthBloc` es global (en `MultiBlocProvider` del `main.dart`). Los demás BLoCs se crean con `BlocProvider` dentro de cada pantalla.
- **Eventos privados**: La visibilidad de eventos privados se controla en RLS via la tabla `evento_grupos` (muchos-a-muchos entre `eventos` y `grupos_ruta`).
- **Sesiones en vivo**: El mapa compartido (`MapaCompartidoScreen`) usa estado local (`StatefulWidget`) en lugar de BLoC por la naturaleza reactiva de los streams de Supabase Realtime.
- **Notificaciones**: Los triggers de BD invocan Edge Functions de Supabase que llaman a Firebase Cloud Messaging.
