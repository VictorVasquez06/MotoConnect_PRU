# Patrones de Diseño en MotoConnect

Este documento describe los patrones de diseño implementados en MotoConnect y cómo se utilizan.

## 1. BLoC Pattern (Business Logic Component)

### Descripción
BLoC es el patrón principal de gestión de estado en MotoConnect. Separa la lógica de negocio de la interfaz de usuario mediante un flujo unidireccional de datos.

### Flujo
```
Events → BLoC → States → UI
```

### Componentes
- **Events**: Acciones que el usuario o sistema desencadena
- **States**: Estados inmutables que representa la UI
- **BLoC**: Procesa eventos y emite nuevos estados

### Ejemplo: AuthBloc

**Events** (`auth_event.dart`):
```dart
sealed class AuthEvent extends Equatable {
  const AuthEvent();
  @override
  List<Object?> get props => [];
}

class AuthCheckRequested extends AuthEvent {
  const AuthCheckRequested();
}

class AuthLoginSucceeded extends AuthEvent {
  const AuthLoginSucceeded();
}

class AuthLogoutRequested extends AuthEvent {
  const AuthLogoutRequested();
}
```

**States** (`auth_state.dart`):
```dart
enum AuthStatus { unknown, authenticated, unauthenticated }

class AuthState extends Equatable {
  final AuthStatus status;

  const AuthState._({this.status = AuthStatus.unknown});

  const AuthState.unknown() : this._();
  const AuthState.authenticated() : this._(status: AuthStatus.authenticated);
  const AuthState.unauthenticated() : this._(status: AuthStatus.unauthenticated);

  @override
  List<Object?> get props => [status];
}
```

**BLoC** (`auth_bloc.dart`):
```dart
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthRepository _authRepository;

  AuthBloc({AuthRepository? authRepository})
      : _authRepository = authRepository ?? AuthRepository(),
        super(const AuthState.unknown()) {
    on<AuthCheckRequested>(_onAuthCheckRequested);
    on<AuthLoginSucceeded>(_onAuthLoginSucceeded);
    on<AuthLogoutRequested>(_onAuthLogoutRequested);
  }

  Future<void> _onAuthCheckRequested(
    AuthCheckRequested event,
    Emitter<AuthState> emit,
  ) async {
    final isAuthenticated = await _authRepository.isAuthenticated();
    if (isAuthenticated) {
      emit(const AuthState.authenticated());
    } else {
      emit(const AuthState.unauthenticated());
    }
  }
}
```

**Uso en UI**:
```dart
// Proporcionar BLoC
BlocProvider<AuthBloc>(
  create: (_) => AuthBloc(),
  child: const MyApp(),
)

// Escuchar estados
BlocListener<AuthBloc, AuthState>(
  listener: (context, state) {
    if (state.status == AuthStatus.authenticated) {
      Navigator.pushReplacementNamed(context, '/home');
    }
  },
)

// Construir UI basada en estado
BlocBuilder<AuthBloc, AuthState>(
  builder: (context, state) {
    switch (state.status) {
      case AuthStatus.authenticated:
        return HomeScreen();
      case AuthStatus.unauthenticated:
        return LoginScreen();
      default:
        return SplashScreen();
    }
  },
)

// Disparar eventos
context.read<AuthBloc>().add(const AuthLogoutRequested());
```

### BLoCs en MotoConnect

| BLoC | Ubicación | Responsabilidad |
|------|-----------|-----------------|
| AuthBloc | `blocs/auth/auth/` | Estado global de autenticación |
| LoginBloc | `blocs/auth/login/` | Proceso de login |
| HomeBloc | `blocs/home/` | Estado del dashboard |
| RoutesBloc | `blocs/routes/` | Gestión de rutas |
| NavigationBloc | `blocs/routes/navigation/` | Navegación turn-by-turn |
| SavedRoutesBloc | `blocs/routes/saved_routes/` | Rutas guardadas |
| EventsBloc | `blocs/events/` | Eventos |
| CommunityBloc | `blocs/community/` | Posts y comunidad |
| TalleresBloc | `blocs/talleres/` | Talleres |
| ProfileBloc | `blocs/profile/` | Perfil de usuario |

---

## 2. Repository Pattern

### Descripción
El patrón Repository abstrae la fuente de datos del resto de la aplicación. Proporciona una API limpia para acceder a datos sin importar de dónde provienen.

### Beneficios
- Abstrae la fuente de datos (API, local, cache)
- Facilita testing con mocks
- Permite cambiar implementación sin afectar BLoCs/UseCases
- Centraliza la lógica de acceso a datos

### Estructura
```
BLoC/UseCase → Repository → API Service → External Source
                         → Local Service → SQLite/SharedPrefs
                         → Cache Service → Memory
```

### Ejemplo: AuthRepository

```dart
class AuthRepository {
  final AuthApiService _apiService;

  AuthRepository({AuthApiService? apiService})
      : _apiService = apiService ?? AuthApiService();

  Future<bool> isAuthenticated() async {
    try {
      final user = await _apiService.getCurrentUser();
      return user != null;
    } catch (e) {
      return false;
    }
  }

  Future<UserModel> signIn({
    required String email,
    required String password,
  }) async {
    try {
      return await _apiService.signIn(email: email, password: password);
    } catch (e) {
      rethrow;
    }
  }

  Future<UserModel> signUp({
    required String email,
    required String password,
    required String nombre,
  }) async {
    return await _apiService.signUp(
      email: email,
      password: password,
      nombre: nombre,
    );
  }

  Future<void> signOut() async {
    await _apiService.signOut();
  }

  Future<UserModel?> getCurrentUser() async {
    try {
      return await _apiService.getCurrentUser();
    } catch (e) {
      return null;
    }
  }

  Future<UserModel> signInWithGoogle() async {
    return await _apiService.signInWithGoogle();
  }
}
```

### Repositorios en MotoConnect

| Repositorio | Servicio API | Descripción |
|-------------|--------------|-------------|
| AuthRepository | AuthApiService | Autenticación y sesión |
| UserRepository | UserApiService | Perfil de usuario |
| RouteRepository | RouteApiService | CRUD de rutas |
| EventRepository | EventApiService | CRUD de eventos |
| PostRepository | PostApiService | Posts de comunidad |
| TallerRepository | TallerApiService | Talleres mecánicos |
| NavigationRepository | Google Services | Navegación |
| GrupoRepository | - | Grupos de ruta |

---

## 3. Singleton Pattern

### Descripción
El patrón Singleton asegura que una clase tenga solo una instancia y proporciona un punto de acceso global a ella.

### Uso en MotoConnect
Se utiliza principalmente para configuraciones y clientes que deben ser únicos:

### Ejemplo: SupabaseConfig

```dart
class SupabaseConfig {
  // Instancia única
  static SupabaseClient? _instance;

  // Constructor privado para prevenir instanciación directa
  SupabaseConfig._();

  // Getter para obtener la instancia
  static SupabaseClient get client {
    if (_instance == null) {
      throw Exception(
        'Supabase no ha sido inicializado. '
        'Llama a SupabaseConfig.initialize() primero.',
      );
    }
    return _instance!;
  }

  // Método de inicialización
  static Future<void> initialize({
    required String url,
    required String anonKey,
  }) async {
    await Supabase.initialize(
      url: url,
      anonKey: anonKey,
      authOptions: const FlutterAuthClientOptions(
        authFlowType: AuthFlowType.pkce,
      ),
    );
    _instance = Supabase.instance.client;
  }

  // Verificar si está inicializado
  static bool get isInitialized => _instance != null;
}
```

### Uso:
```dart
// En main.dart
await SupabaseConfig.initialize(
  url: 'https://xxx.supabase.co',
  anonKey: 'xxx',
);

// En cualquier parte de la app
final supabase = SupabaseConfig.client;
```

---

## 4. Dependency Injection (DI)

### Descripción
La Inyección de Dependencias es un patrón donde las dependencias de un objeto se proporcionan externamente en lugar de crearlas internamente.

### Beneficios
- Facilita testing (inyectar mocks)
- Desacopla componentes
- Mejora la flexibilidad y mantenibilidad

### Implementación en MotoConnect

#### Constructor Injection
Las dependencias se pasan a través del constructor:

```dart
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthRepository _authRepository;

  // Inyección con valor por defecto
  AuthBloc({AuthRepository? authRepository})
      : _authRepository = authRepository ?? AuthRepository(),
        super(const AuthState.unknown());
}
```

```dart
class AuthRepository {
  final AuthApiService _apiService;

  // Inyección opcional
  AuthRepository({AuthApiService? apiService})
      : _apiService = apiService ?? AuthApiService();
}
```

#### BlocProvider para Inyección en UI
```dart
// En main.dart
MultiBlocProvider(
  providers: [
    BlocProvider<AuthBloc>(
      create: (_) => AuthBloc(),
    ),
    BlocProvider<HomeBloc>(
      create: (context) => HomeBloc(
        userRepository: UserRepository(),
      ),
    ),
  ],
  child: const MotoConnectApp(),
)
```

#### Testing con DI
```dart
// Mock del repositorio
class MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  late AuthBloc authBloc;
  late MockAuthRepository mockAuthRepository;

  setUp(() {
    mockAuthRepository = MockAuthRepository();
    authBloc = AuthBloc(authRepository: mockAuthRepository);
  });

  test('emits authenticated when login succeeds', () async {
    when(() => mockAuthRepository.isAuthenticated())
        .thenAnswer((_) async => true);

    authBloc.add(const AuthCheckRequested());

    await expectLater(
      authBloc.stream,
      emits(const AuthState.authenticated()),
    );
  });
}
```

---

## 5. Use Case Pattern

### Descripción
Los Use Cases (o Interactors) encapsulan una única operación de negocio. Representan acciones específicas que el usuario puede realizar.

### Beneficios
- Un Use Case = Una acción de negocio
- Reutilizables en diferentes BLoCs
- Facilita testing de lógica de negocio
- Documenta las capacidades del sistema

### Estructura
```dart
abstract class UseCase<Type, Params> {
  Future<Type> call(Params params);
}
```

### Ejemplo: LoginUseCase

```dart
class LoginParams {
  final String email;
  final String password;

  LoginParams({required this.email, required this.password});
}

class LoginUseCase {
  final AuthRepository _repository;

  LoginUseCase(this._repository);

  Future<UserModel> call(LoginParams params) async {
    // Validaciones de negocio
    if (params.email.isEmpty || params.password.isEmpty) {
      throw ValidationException('Email y contraseña son requeridos');
    }

    // Lógica de negocio
    return await _repository.signIn(
      email: params.email,
      password: params.password,
    );
  }
}
```

### Use Cases por Módulo

#### Auth
- `LoginUseCase`
- `RegisterUseCase`
- `LogoutUseCase`
- `CheckAuthStatusUseCase`

#### Routes
- `GetRoutesUseCase`
- `GetSavedRoutesUseCase`
- `SaveRouteUseCase`
- `DeleteRouteUseCase`

#### Navigation
- `StartNavigationUseCase`
- `UpdateNavigationProgressUseCase`
- `PauseNavigationUseCase`
- `ResumeNavigationUseCase`
- `EndNavigationUseCase`
- `RecalculateRouteUseCase`

#### Events
- `GetEventsUseCase`
- `GetEventDetailsUseCase`
- `CreateEventUseCase`
- `JoinEventUseCase`

#### Community
- `GetPostsUseCase`
- `CreatePostUseCase`
- `LikePostUseCase`
- `CommentPostUseCase`

#### Talleres
- `GetTalleresUseCase`
- `GetTallerDetailsUseCase`
- `RateTallerUseCase`

---

## 6. Factory Pattern

### Descripción
El patrón Factory proporciona una forma de crear objetos sin exponer la lógica de creación.

### Uso en Modelos
Los modelos utilizan factory constructors para crear instancias desde JSON:

```dart
class UserModel {
  final String id;
  final String email;
  final String nombre;
  final String? avatarUrl;
  final String? modeloMoto;

  UserModel({
    required this.id,
    required this.email,
    required this.nombre,
    this.avatarUrl,
    this.modeloMoto,
  });

  // Factory constructor desde JSON
  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as String,
      email: json['email'] as String,
      nombre: json['nombre'] as String,
      avatarUrl: json['avatar_url'] as String?,
      modeloMoto: json['modelo_moto'] as String?,
    );
  }

  // Conversión a JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'nombre': nombre,
      'avatar_url': avatarUrl,
      'modelo_moto': modeloMoto,
    };
  }

  // Factory para crear copia con modificaciones
  UserModel copyWith({
    String? nombre,
    String? avatarUrl,
    String? modeloMoto,
  }) {
    return UserModel(
      id: id,
      email: email,
      nombre: nombre ?? this.nombre,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      modeloMoto: modeloMoto ?? this.modeloMoto,
    );
  }
}
```

---

## 7. Observer Pattern

### Descripción
BLoC utiliza internamente el patrón Observer mediante Streams. Los widgets se suscriben a los estados del BLoC y reaccionan a cambios.

### Implementación
```dart
// El BLoC emite estados (Observable)
class NavigationBloc extends Bloc<NavigationEvent, NavigationState> {
  // ...

  void _onUpdateProgress(...) {
    // Emitir nuevo estado notifica a todos los observers
    emit(NavigationInProgress(progress: newProgress));
  }
}

// Los widgets observan los estados
BlocBuilder<NavigationBloc, NavigationState>(
  builder: (context, state) {
    if (state is NavigationInProgress) {
      return NavigationActiveWidget(progress: state.progress);
    }
    return InitialWidget();
  },
)
```

---

## 8. Strategy Pattern

### Descripción
El patrón Strategy permite definir una familia de algoritmos, encapsularlos y hacerlos intercambiables.

### Uso: Servicios de Navegación
```dart
abstract class DirectionsService {
  Future<DirectionsResponse> getDirections(LatLng origin, LatLng destination);
}

class GoogleDirectionsService implements DirectionsService {
  @override
  Future<DirectionsResponse> getDirections(LatLng origin, LatLng destination) {
    // Implementación con Google Directions API
  }
}

// Potencial implementación alternativa
class MapboxDirectionsService implements DirectionsService {
  @override
  Future<DirectionsResponse> getDirections(LatLng origin, LatLng destination) {
    // Implementación con Mapbox API
  }
}
```

---

## Resumen de Patrones

| Patrón | Uso Principal | Ubicación |
|--------|---------------|-----------|
| BLoC | Gestión de estado | `presentation/blocs/` |
| Repository | Abstracción de datos | `data/repositories/` |
| Singleton | Configuraciones únicas | `core/config/` |
| DI | Testing y flexibilidad | Constructores |
| Use Case | Lógica de negocio | `domain/usecases/` |
| Factory | Creación de modelos | `data/models/` |
| Observer | Reactividad UI | BLoC + Widgets |
| Strategy | Algoritmos intercambiables | Services |

---

*Para ver cómo estos patrones interactúan, consulta [ARCHITECTURE.md](./ARCHITECTURE.md).*
