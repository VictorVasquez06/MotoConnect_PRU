# Diagramas de MotoConnect

Este documento contiene los diagramas técnicos del proyecto MotoConnect en formato Mermaid.

## 1. Diagrama de Arquitectura General

```mermaid
graph TB
    subgraph Presentation["Presentation Layer"]
        UI[Screens/Views]
        Widgets[Widgets]
        BLoCs[BLoCs]
    end

    subgraph Domain["Domain Layer"]
        UseCases[Use Cases]
    end

    subgraph Data["Data Layer"]
        Repos[Repositories]
        Services[API Services]
        Models[Models]
    end

    subgraph External["External Services"]
        Supabase[(Supabase)]
        GoogleMaps[Google Maps SDK]
        DirectionsAPI[Directions API]
        PlacesAPI[Places API]
    end

    UI --> BLoCs
    Widgets --> BLoCs
    BLoCs --> UseCases
    UseCases --> Repos
    Repos --> Services
    Services --> Models
    Services --> Supabase
    Services --> DirectionsAPI
    UI --> GoogleMaps
    UI --> PlacesAPI
```

## 2. Diagrama ER de Base de Datos

```mermaid
erDiagram
    usuarios ||--o{ rutas_realizadas : "crea"
    usuarios ||--o{ eventos : "organiza"
    usuarios ||--o{ participantes_eventos : "participa"
    usuarios ||--o{ comentarios_comunidad : "publica"
    usuarios ||--o{ reacciones_comunidad : "reacciona"
    usuarios ||--o{ grupos_ruta : "crea"
    usuarios ||--o{ miembros_grupo : "es_miembro"
    usuarios ||--o{ sesiones_ruta_activa : "inicia"
    usuarios ||--o{ ubicaciones_tiempo_real : "tiene"

    eventos ||--o{ participantes_eventos : "tiene"
    comentarios_comunidad ||--o{ reacciones_comunidad : "tiene"
    grupos_ruta ||--o{ miembros_grupo : "tiene"
    grupos_ruta ||--o{ sesiones_ruta_activa : "tiene"
    sesiones_ruta_activa ||--o{ ubicaciones_tiempo_real : "contiene"

    usuarios {
        uuid id PK
        string email
        string nombre
        string avatar_url
        string modelo_moto
        timestamp created_at
    }

    rutas_realizadas {
        uuid id PK
        uuid usuario_id FK
        string nombre
        point origen
        point destino
        float distancia_km
        float duracion_minutos
        string polyline
        timestamp fecha
    }

    eventos {
        uuid id PK
        uuid organizador_id FK
        string titulo
        text descripcion
        point ubicacion
        timestamp fecha_inicio
        timestamp fecha_fin
        string imagen_url
        int max_participantes
    }

    participantes_eventos {
        uuid id PK
        uuid evento_id FK
        uuid usuario_id FK
        string estado
        timestamp inscrito_en
    }

    comentarios_comunidad {
        uuid id PK
        uuid usuario_id FK
        string tipo
        text contenido
        string imagen_url
        uuid ruta_id
        uuid evento_id
        timestamp created_at
    }

    reacciones_comunidad {
        uuid id PK
        uuid post_id FK
        uuid usuario_id FK
        string tipo
        timestamp created_at
    }

    talleres {
        uuid id PK
        string nombre
        string direccion
        point ubicacion
        string telefono
        float rating
        string imagen_url
    }

    grupos_ruta {
        uuid id PK
        uuid creador_id FK
        string nombre
        text descripcion
        string codigo_invitacion
        boolean es_privado
        timestamp created_at
    }

    miembros_grupo {
        uuid id PK
        uuid grupo_id FK
        uuid usuario_id FK
        string rol
        timestamp unido_en
    }

    sesiones_ruta_activa {
        uuid id PK
        uuid grupo_id FK
        uuid iniciador_id FK
        string estado
        point destino
        timestamp iniciado_en
        timestamp finalizado_en
    }

    ubicaciones_tiempo_real {
        uuid id PK
        uuid sesion_id FK
        uuid usuario_id FK
        point ubicacion
        float velocidad
        float direccion
        timestamp timestamp
    }
```

## 3. Diagrama de Secuencia - Autenticación

```mermaid
sequenceDiagram
    actor User
    participant Screen as LoginScreen
    participant Bloc as LoginBloc
    participant Repo as AuthRepository
    participant Service as AuthApiService
    participant Supabase as Supabase Auth

    User->>Screen: Ingresa credenciales
    User->>Screen: Presiona "Iniciar Sesión"
    Screen->>Bloc: LoginSubmitted(email, password)
    Bloc->>Bloc: emit(LoginLoading)
    Bloc->>Repo: signIn(email, password)
    Repo->>Service: signIn(email, password)
    Service->>Supabase: signInWithPassword()

    alt Login Exitoso
        Supabase-->>Service: AuthResponse(user)
        Service->>Service: Obtener perfil de usuario
        Service-->>Repo: UserModel
        Repo-->>Bloc: UserModel
        Bloc->>Bloc: emit(LoginSuccess)
        Bloc->>Bloc: AuthBloc.add(AuthLoginSucceeded)
        Screen-->>User: Navegar a HomeScreen
    else Credenciales Inválidas
        Supabase-->>Service: AuthException
        Service-->>Repo: throw Exception
        Repo-->>Bloc: Exception
        Bloc->>Bloc: emit(LoginFailure)
        Screen-->>User: Mostrar error
    end
```

## 4. Diagrama de Secuencia - Navegación Turn-by-Turn

```mermaid
sequenceDiagram
    actor User
    participant NavScreen as NavigationScreen
    participant NavBloc as NavigationBloc
    participant NavRepo as NavigationRepository
    participant DirService as GoogleDirectionsService
    participant TrackService as NavigationTrackingService
    participant VoiceService as NavigationVoiceService
    participant GoogleAPI as Google Directions API

    User->>NavScreen: Selecciona destino
    NavScreen->>NavBloc: StartNavigation(origen, destino)
    NavBloc->>NavRepo: getDirections(origen, destino)
    NavRepo->>DirService: getDirections()
    DirService->>GoogleAPI: HTTP Request
    GoogleAPI-->>DirService: DirectionsResponse
    DirService-->>NavRepo: DirectionsResponse
    NavRepo-->>NavBloc: NavigationSession
    NavBloc->>NavBloc: emit(NavigationActive)
    NavScreen-->>User: Mostrar mapa con ruta

    loop Cada segundo
        TrackService->>TrackService: Obtener ubicación GPS
        TrackService->>NavBloc: UpdateLocation(position)
        NavBloc->>NavBloc: Calcular progreso
        NavBloc->>NavBloc: emit(NavigationProgress)

        alt Próximo paso cercano
            NavBloc->>VoiceService: speak(instrucción)
            VoiceService-->>User: Instrucción de voz
        end

        alt Usuario se desvía
            NavBloc->>NavRepo: recalculateRoute()
            NavRepo->>DirService: getDirections()
            DirService->>GoogleAPI: HTTP Request
            GoogleAPI-->>DirService: Nueva ruta
            NavBloc->>NavBloc: emit(RouteRecalculated)
        end
    end

    User->>NavScreen: Finalizar navegación
    NavScreen->>NavBloc: EndNavigation
    NavBloc->>NavBloc: emit(NavigationCompleted)
    NavScreen-->>User: Mostrar resumen
```

## 5. Diagrama de Estados - AuthBloc

```mermaid
stateDiagram-v2
    [*] --> Unknown: App inicia

    Unknown --> Checking: AuthCheckRequested

    Checking --> Authenticated: Usuario con sesión
    Checking --> Unauthenticated: Sin sesión activa
    Checking --> Unauthenticated: Error de verificación

    Unauthenticated --> Authenticated: AuthLoginSucceeded

    Authenticated --> Unauthenticated: AuthLogoutRequested

    Authenticated --> [*]: App cierra
    Unauthenticated --> [*]: App cierra
```

## 6. Diagrama de Estados - NavigationBloc

```mermaid
stateDiagram-v2
    [*] --> Idle: Estado inicial

    Idle --> Loading: StartNavigation

    Loading --> Active: Ruta obtenida
    Loading --> Error: Error de API

    Error --> Loading: Reintentar
    Error --> Idle: Cancelar

    Active --> Paused: PauseNavigation
    Active --> Active: UpdateProgress
    Active --> Recalculating: Desvío detectado
    Active --> Completed: Llegó al destino

    Paused --> Active: ResumeNavigation
    Paused --> Idle: EndNavigation

    Recalculating --> Active: Nueva ruta calculada
    Recalculating --> Error: Error de recálculo

    Completed --> Idle: Cerrar resumen

    Idle --> [*]
```

## 7. Diagrama de Navegación de Pantallas

```mermaid
flowchart TB
    Splash[SplashScreen]

    subgraph Auth["Autenticación"]
        Login[LoginScreen]
        Register[RegisterScreen]
    end

    subgraph Main["Principal"]
        Home[HomeScreen]

        subgraph Routes["Rutas"]
            RoutesMain[RutasScreen]
            SavedRoutes[SavedRoutesScreen]
            RouteDetail[RouteDetailScreen]
            CreateRoute[CreateRouteScreen]
            MapPicker[MapPickerScreen]
            Navigation[NavigationScreen]
        end

        subgraph Events["Eventos"]
            EventsMain[EventsScreen]
            EventDetail[EventDetailScreen]
            CreateEvent[CreateEventScreen]
        end

        subgraph Community["Comunidad"]
            CommunityMain[CommunityScreen]
            PostDetail[PostDetailScreen]
            CreatePost[CreatePostScreen]
        end

        subgraph Talleres["Talleres"]
            TalleresMain[TalleresScreen]
            TallerDetail[TallerDetailScreen]
        end

        subgraph Groups["Grupos"]
            GroupsMain[GruposScreen]
            GroupDetail[DetalleGrupoScreen]
            CreateGroup[CrearGrupoScreen]
            EditGroup[EditarGrupoScreen]
            JoinGroup[UnirseGrupoScreen]
            SharedMap[MapaCompartidoScreen]
        end

        subgraph Profile["Perfil"]
            ProfileMain[ProfileScreen]
            EditProfile[EditProfileScreen]
        end
    end

    Splash --> Login
    Splash --> Home
    Login --> Register
    Login --> Home
    Register --> Login

    Home --> RoutesMain
    Home --> EventsMain
    Home --> CommunityMain
    Home --> TalleresMain
    Home --> GroupsMain
    Home --> ProfileMain

    RoutesMain --> SavedRoutes
    RoutesMain --> RouteDetail
    RoutesMain --> CreateRoute
    RoutesMain --> MapPicker
    RouteDetail --> Navigation

    EventsMain --> EventDetail
    EventsMain --> CreateEvent

    CommunityMain --> PostDetail
    CommunityMain --> CreatePost

    TalleresMain --> TallerDetail

    GroupsMain --> GroupDetail
    GroupsMain --> CreateGroup
    GroupsMain --> JoinGroup
    GroupDetail --> EditGroup
    GroupDetail --> SharedMap

    ProfileMain --> EditProfile
```

## 8. Diagrama de Flujo - Crear Ruta

```mermaid
flowchart TD
    A[Usuario abre RutasScreen] --> B{¿Tiene ubicación?}
    B -->|No| C[Solicitar permiso]
    C --> D{¿Permiso otorgado?}
    D -->|No| E[Mostrar error]
    D -->|Sí| F[Obtener ubicación actual]
    B -->|Sí| F

    F --> G[Mostrar mapa con ubicación]
    G --> H[Usuario selecciona destino]

    H --> I{¿Selección válida?}
    I -->|Buscar lugar| J[Abrir MapPickerScreen]
    I -->|Tocar en mapa| K[Marcar punto]

    J --> L[Buscar en Places API]
    L --> M[Mostrar resultados]
    M --> N[Usuario selecciona]
    N --> K

    K --> O[Llamar Directions API]
    O --> P{¿Ruta encontrada?}
    P -->|No| Q[Mostrar error]
    P -->|Sí| R[Dibujar ruta en mapa]

    R --> S[Mostrar duración y distancia]
    S --> T{¿Usuario confirma?}
    T -->|No| H
    T -->|Sí| U[Iniciar NavigationScreen]

    U --> V[Navegación activa]
    V --> W{¿Llegó al destino?}
    W -->|No| V
    W -->|Sí| X[Mostrar resumen]
    X --> Y{¿Guardar ruta?}
    Y -->|No| Z[Volver a RutasScreen]
    Y -->|Sí| AA[Guardar en Supabase]
    AA --> Z
```

## 9. Diagrama de Componentes

```mermaid
graph TB
    subgraph Flutter["Flutter App"]
        subgraph Presentation["Presentation"]
            Views[Views/Screens]
            Widgets[Widgets]
            Blocs[BLoCs]
        end

        subgraph Domain["Domain"]
            UseCases[Use Cases]
        end

        subgraph Data["Data"]
            Repositories[Repositories]
            ApiServices[API Services]
            LocalServices[Local Services]
            Models[Models]
        end

        subgraph Core["Core"]
            Config[Config]
            Constants[Constants]
            Theme[Theme]
            Utils[Utils]
        end

        subgraph AdditionalServices["Additional Services"]
            LocationService[Location Tracking]
            VoiceService[Voice Service]
            MarkerManager[Marker Manager]
        end
    end

    subgraph External["External Services"]
        Supabase[(Supabase)]
        SupaAuth[Auth]
        SupaDB[PostgreSQL]
        SupaStorage[Storage]

        Google[Google Cloud]
        Maps[Maps SDK]
        Directions[Directions API]
        Places[Places API]
        OAuth[OAuth 2.0]
    end

    Views --> Blocs
    Blocs --> UseCases
    UseCases --> Repositories
    Repositories --> ApiServices
    ApiServices --> Supabase
    ApiServices --> Google

    LocalServices --> Flutter

    Supabase --> SupaAuth
    Supabase --> SupaDB
    Supabase --> SupaStorage

    Google --> Maps
    Google --> Directions
    Google --> Places
    Google --> OAuth

    Views --> Maps
    AdditionalServices --> Blocs
```

## 10. Diagrama de Secuencia - Crear Post

```mermaid
sequenceDiagram
    actor User
    participant Screen as CreatePostScreen
    participant Bloc as CommunityBloc
    participant UseCase as CreatePostUseCase
    participant Repo as PostRepository
    participant Service as PostApiService
    participant Storage as Supabase Storage
    participant DB as Supabase Database

    User->>Screen: Escribe contenido
    User->>Screen: Selecciona imagen (opcional)

    alt Con imagen
        Screen->>Screen: ImagePicker.pickImage()
        Screen-->>User: Mostrar preview
    end

    User->>Screen: Presiona "Publicar"
    Screen->>Bloc: CreatePost(content, image?)
    Bloc->>Bloc: emit(CommunityLoading)
    Bloc->>UseCase: execute(content, image?)
    UseCase->>Repo: createPost(content, image?)
    Repo->>Service: createPost()

    alt Con imagen
        Service->>Storage: upload(image)
        Storage-->>Service: imageUrl
    end

    Service->>DB: insert(post_data)
    DB-->>Service: PostModel
    Service-->>Repo: PostModel
    Repo-->>UseCase: PostModel
    UseCase-->>Bloc: PostModel
    Bloc->>Bloc: emit(PostCreated)
    Bloc->>Bloc: Agregar post a lista
    Screen-->>User: Cerrar y mostrar feed
```

## Notas sobre Mermaid

Para visualizar estos diagramas:

1. **GitHub/GitLab**: Los archivos `.md` con bloques de código Mermaid se renderizan automáticamente.

2. **VS Code**: Instalar la extensión "Markdown Preview Mermaid Support".

3. **Online**: Usar [Mermaid Live Editor](https://mermaid.live/) para editar y exportar.

4. **Documentación**: Integrar con herramientas como Docusaurus o MkDocs que soportan Mermaid.

---

*Diagramas actualizados: Febrero 2026*
