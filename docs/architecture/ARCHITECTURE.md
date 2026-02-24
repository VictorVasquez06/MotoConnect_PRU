# Arquitectura de MotoConnect

## Visión General

MotoConnect está construido siguiendo los principios de **Clean Architecture** adaptados para Flutter, con una separación clara entre capas que facilita el testing, mantenimiento y escalabilidad del proyecto.

## Diagrama de Arquitectura

```
┌─────────────────────────────────────────────────────────────────────────┐
│                          PRESENTATION LAYER                              │
│  ┌─────────────┐   ┌─────────────┐   ┌─────────────┐   ┌─────────────┐  │
│  │   Screens   │   │   Widgets   │   │    BLoCs    │   │   States    │  │
│  │   (Views)   │   │             │   │             │   │   Events    │  │
│  └──────┬──────┘   └──────┬──────┘   └──────┬──────┘   └──────┬──────┘  │
│         │                 │                 │                 │          │
└─────────┼─────────────────┼─────────────────┼─────────────────┼──────────┘
          │                 │                 │                 │
          └─────────────────┴────────┬────────┴─────────────────┘
                                     │
                                     ▼
┌─────────────────────────────────────────────────────────────────────────┐
│                            DOMAIN LAYER                                  │
│  ┌─────────────────────────────────────────────────────────────────────┐│
│  │                           Use Cases                                  ││
│  │   ┌─────────────┐ ┌─────────────┐ ┌─────────────┐ ┌─────────────┐   ││
│  │   │    Auth     │ │   Routes    │ │   Events    │ │  Community  │   ││
│  │   │  UseCases   │ │  UseCases   │ │  UseCases   │ │  UseCases   │   ││
│  │   └─────────────┘ └─────────────┘ └─────────────┘ └─────────────┘   ││
│  └─────────────────────────────────────────────────────────────────────┘│
└────────────────────────────────────┬────────────────────────────────────┘
                                     │
                                     ▼
┌─────────────────────────────────────────────────────────────────────────┐
│                             DATA LAYER                                   │
│  ┌─────────────────────────────────────────────────────────────────────┐│
│  │                          Repositories                                ││
│  │   ┌────────────┐ ┌────────────┐ ┌────────────┐ ┌────────────┐       ││
│  │   │   Auth     │ │   Route    │ │   Event    │ │   Post     │       ││
│  │   │ Repository │ │ Repository │ │ Repository │ │ Repository │       ││
│  │   └─────┬──────┘ └─────┬──────┘ └─────┬──────┘ └─────┬──────┘       ││
│  └─────────┼──────────────┼──────────────┼──────────────┼──────────────┘│
│            │              │              │              │                │
│  ┌─────────▼──────────────▼──────────────▼──────────────▼──────────────┐│
│  │                          API Services                                ││
│  │   ┌────────────┐ ┌────────────┐ ┌────────────┐ ┌────────────┐       ││
│  │   │  AuthAPI   │ │  RouteAPI  │ │  EventAPI  │ │  PostAPI   │       ││
│  │   │  Service   │ │  Service   │ │  Service   │ │  Service   │       ││
│  │   └────────────┘ └────────────┘ └────────────┘ └────────────┘       ││
│  └─────────────────────────────────────────────────────────────────────┘│
│                                                                          │
│  ┌─────────────────────────────────────────────────────────────────────┐│
│  │                             Models                                   ││
│  │   UserModel, RouteModel, EventModel, PostModel, TallerModel, etc.   ││
│  └─────────────────────────────────────────────────────────────────────┘│
└────────────────────────────────────┬────────────────────────────────────┘
                                     │
                                     ▼
┌─────────────────────────────────────────────────────────────────────────┐
│                           CORE / EXTERNAL                                │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐ │
│  │   Supabase   │  │ Google Maps  │  │   Storage    │  │    Theme     │ │
│  │    Client    │  │     SDK      │  │   Service    │  │   Config     │ │
│  └──────────────┘  └──────────────┘  └──────────────┘  └──────────────┘ │
└─────────────────────────────────────────────────────────────────────────┘
```

## Capas de la Arquitectura

### 1. Presentation Layer (Capa de Presentación)

**Ubicación**: `lib/presentation/`

La capa de presentación maneja toda la interfaz de usuario y la interacción con el usuario.

#### Componentes:

##### Views (Screens)
**Ubicación**: `lib/presentation/views/`

Pantallas de la aplicación organizadas por módulo:
- `auth/` - Splash, Login, Register
- `home/` - Pantalla principal
- `routes/` - Rutas, detalle, creación
- `events/` - Eventos, detalle, creación
- `community/` - Feed, posts, detalle
- `talleres/` - Listado, detalle
- `grupos/` - Grupos, sesiones
- `profile/` - Perfil, edición
- `navigation/` - Navegación turn-by-turn

##### BLoCs (Business Logic Components)
**Ubicación**: `lib/presentation/blocs/`

Los BLoCs gestionan el estado de la aplicación:

| BLoC | Responsabilidad |
|------|-----------------|
| `AuthBloc` | Estado global de autenticación |
| `LoginBloc` | Proceso de inicio de sesión |
| `HomeBloc` | Estado del dashboard |
| `RoutesBloc` | Gestión de rutas |
| `NavigationBloc` | Navegación turn-by-turn |
| `SavedRoutesBloc` | Rutas guardadas |
| `EventsBloc` | Eventos de motociclismo |
| `CommunityBloc` | Posts y comunidad |
| `TalleresBloc` | Talleres mecánicos |
| `ProfileBloc` | Perfil de usuario |

##### Widgets
**Ubicación**: `lib/presentation/widgets/`

Widgets reutilizables como campos de búsqueda, dialogs, y componentes de navegación.

### 2. Domain Layer (Capa de Dominio)

**Ubicación**: `lib/domain/`

La capa de dominio contiene la lógica de negocio pura, independiente de frameworks.

#### Use Cases (Casos de Uso)

Cada use case representa una acción específica del negocio:

##### Auth Use Cases
- `LoginUseCase` - Iniciar sesión
- `RegisterUseCase` - Registrar usuario
- `LogoutUseCase` - Cerrar sesión
- `CheckAuthStatusUseCase` - Verificar autenticación

##### Routes Use Cases
- `GetRoutesUseCase` - Obtener rutas
- `GetSavedRoutesUseCase` - Obtener rutas guardadas
- `SaveRouteUseCase` - Guardar ruta
- `DeleteRouteUseCase` - Eliminar ruta

##### Navigation Use Cases
- `StartNavigationUseCase` - Iniciar navegación
- `UpdateNavigationProgressUseCase` - Actualizar progreso
- `PauseNavigationUseCase` - Pausar navegación
- `ResumeNavigationUseCase` - Reanudar navegación
- `EndNavigationUseCase` - Finalizar navegación
- `RecalculateRouteUseCase` - Recalcular ruta

##### Events Use Cases
- `GetEventsUseCase` - Listar eventos
- `GetEventDetailsUseCase` - Detalle de evento
- `CreateEventUseCase` - Crear evento
- `JoinEventUseCase` - Unirse a evento

##### Community Use Cases
- `GetPostsUseCase` - Obtener posts
- `CreatePostUseCase` - Crear publicación
- `LikePostUseCase` - Dar like
- `CommentPostUseCase` - Comentar

##### Talleres Use Cases
- `GetTalleresUseCase` - Listar talleres
- `GetTallerDetailsUseCase` - Detalle de taller
- `RateTallerUseCase` - Calificar taller

### 3. Data Layer (Capa de Datos)

**Ubicación**: `lib/data/`

La capa de datos maneja toda la comunicación con fuentes de datos externas.

#### Models
**Ubicación**: `lib/data/models/`

Modelos de datos que representan las entidades:

| Modelo | Descripción |
|--------|-------------|
| `UserModel` | Usuario de la aplicación |
| `RouteModel` | Ruta de motocicleta |
| `EventModel` | Evento de motociclismo |
| `EventParticipantModel` | Participante de evento |
| `PostModel` | Publicación de comunidad |
| `TallerModel` | Taller mecánico |
| `TallerDetailsModels` | Detalles de taller |
| `GrupoRutaModel` | Grupo de ruta |
| `MiembroGrupoModel` | Miembro de grupo |
| `SolicitudGrupoModel` | Solicitud de unión |
| `SesionRutaActivaModel` | Sesión de ruta activa |
| `ParticipanteSesionModel` | Participante de sesión |
| `RutaSesionModel` | Ruta de sesión |
| `UbicacionTiempoRealModel` | Ubicación en tiempo real |
| `NavigationSession` | Sesión de navegación |
| `NavigationStep` | Paso de navegación |
| `NavigationProgress` | Progreso de navegación |
| `DirectionsResponse` | Respuesta de direcciones |
| `UsuarioBloqueadoGrupoModel` | Usuario bloqueado |

#### Repositories
**Ubicación**: `lib/data/repositories/`

Repositorios que abstraen las fuentes de datos:

| Repositorio | Servicio API | Responsabilidad |
|-------------|--------------|-----------------|
| `AuthRepository` | `AuthApiService` | Autenticación |
| `UserRepository` | `UserApiService` | Usuarios |
| `RouteRepository` | `RouteApiService` | Rutas |
| `EventRepository` | `EventApiService` | Eventos |
| `PostRepository` | `PostApiService` | Posts |
| `TallerRepository` | `TallerApiService` | Talleres |
| `NavigationRepository` | Navigation Services | Navegación |
| `GrupoRepository` | - | Grupos |

#### Services
**Ubicación**: `lib/data/services/`

##### API Services (`api/`)
- `AuthApiService` - Comunicación auth con Supabase
- `UserApiService` - CRUD de usuarios
- `RouteApiService` - CRUD de rutas
- `EventApiService` - CRUD de eventos
- `PostApiService` - CRUD de posts
- `TallerApiService` - CRUD de talleres

##### Local Services (`local/`)
- `CacheService` - Caché local
- `StorageService` - Almacenamiento persistente

##### Navigation Services (`navigation/`)
- `GoogleDirectionsService` - Integración con Directions API
- `NavigationTrackingService` - Tracking de navegación

### 4. Core Layer (Núcleo)

**Ubicación**: `lib/core/`

Componentes compartidos y configuraciones.

#### Config
- `SupabaseConfig` - Inicialización y configuración de Supabase

#### Constants
- `ApiConstants` - URLs, API Keys, nombres de tablas
- `AppConstants` - Constantes de la aplicación
- `RouteConstants` - Constantes de rutas

#### Theme
- `AppTheme` - Configuración del tema visual

#### Utils
- `Validators` - Funciones de validación
- `ErrorHandler` - Manejo centralizado de errores

## Flujo de Datos

### Flujo de Lectura (Obtener Datos)

```
┌──────────┐    ┌──────────┐    ┌──────────┐    ┌──────────┐    ┌──────────┐
│  Screen  │───▶│   BLoC   │───▶│ UseCase  │───▶│Repository│───▶│ Service  │
│          │    │          │    │          │    │          │    │   API    │
└──────────┘    └──────────┘    └──────────┘    └──────────┘    └──────────┘
     ▲                                                               │
     │                                                               │
     │              ┌──────────────────────────────────────────────┐│
     │              │               Supabase                       ││
     │              └──────────────────────────────────────────────┘│
     │                                                               │
     └───────────────────── Response ◀───────────────────────────────┘
```

### Flujo de Escritura (Enviar Datos)

```
┌──────────┐    ┌──────────┐    ┌──────────┐    ┌──────────┐    ┌──────────┐
│  Screen  │───▶│   BLoC   │───▶│ UseCase  │───▶│Repository│───▶│ Service  │
│  (Event) │    │          │    │          │    │          │    │   API    │
└──────────┘    └──────────┘    └──────────┘    └──────────┘    └──────────┘
                     │                                               │
                     │                                               ▼
                     │              ┌──────────────────────────────────────────┐
                     │              │               Supabase                   │
                     │              └──────────────────────────────────────────┘
                     │                                               │
                     ▼                                               │
              ┌──────────┐                                           │
              │  State   │◀──────────── Success/Error ───────────────┘
              │  Update  │
              └──────────┘
```

## Ejemplo: Flujo de Autenticación

### 1. Usuario presiona "Iniciar Sesión"

```dart
// login_screen.dart
ElevatedButton(
  onPressed: () {
    context.read<LoginBloc>().add(
      LoginSubmitted(email: _email, password: _password),
    );
  },
)
```

### 2. LoginBloc procesa el evento

```dart
// login_bloc.dart
Future<void> _onLoginSubmitted(
  LoginSubmitted event,
  Emitter<LoginState> emit,
) async {
  emit(LoginLoading());
  try {
    final user = await _authRepository.signIn(
      email: event.email,
      password: event.password,
    );
    emit(LoginSuccess(user));
  } catch (e) {
    emit(LoginFailure(e.toString()));
  }
}
```

### 3. Repository delega al servicio

```dart
// auth_repository.dart
Future<UserModel> signIn({
  required String email,
  required String password,
}) async {
  return await _apiService.signIn(email: email, password: password);
}
```

### 4. Service comunica con Supabase

```dart
// auth_api_service.dart
Future<UserModel> signIn({
  required String email,
  required String password,
}) async {
  final response = await _supabase.auth.signInWithPassword(
    email: email,
    password: password,
  );
  // Procesar y retornar UserModel
}
```

## Principios de Diseño

### 1. Separación de Responsabilidades
Cada componente tiene una única responsabilidad claramente definida.

### 2. Inversión de Dependencias
Las capas superiores dependen de abstracciones, no de implementaciones concretas.

### 3. Flujo Unidireccional de Datos
Los datos fluyen en una sola dirección: UI → BLoC → Repository → Service → External.

### 4. Inmutabilidad de Estados
Los estados de BLoC son inmutables, facilitando el debugging y testing.

### 5. Inyección de Dependencias
Las dependencias se inyectan a través de constructores, facilitando el testing.

## Ventajas de esta Arquitectura

1. **Testabilidad**: Cada componente puede testearse de forma aislada
2. **Mantenibilidad**: Cambios en una capa no afectan a las otras
3. **Escalabilidad**: Fácil agregar nuevas funcionalidades
4. **Reutilización**: Componentes pueden reutilizarse en diferentes contextos
5. **Claridad**: Estructura predecible y fácil de entender

## Archivos Clave

| Archivo | Propósito |
|---------|-----------|
| `lib/main.dart` | Punto de entrada, rutas, tema |
| `lib/core/config/supabase_config.dart` | Configuración de Supabase |
| `lib/core/constants/api_constants.dart` | Constantes de API |
| `lib/data/repositories/auth_repository.dart` | Ejemplo de Repository |
| `lib/presentation/blocs/auth/auth/auth_bloc.dart` | Ejemplo de BLoC |

---

Para más detalles sobre patrones específicos, ver [PATTERNS.md](./PATTERNS.md).
