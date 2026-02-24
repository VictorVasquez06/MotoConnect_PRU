# Módulo de Autenticación - MotoConnect

## Descripción

El módulo de autenticación gestiona todo el ciclo de vida de la sesión del usuario en MotoConnect, incluyendo registro, inicio de sesión, cierre de sesión y recuperación de contraseña.

## Características

- Login con email/contraseña
- Login con Google (OAuth 2.0)
- Registro de nuevos usuarios
- Recuperación de contraseña por email
- Gestión de sesión persistente
- Verificación automática de sesión al iniciar

## Arquitectura

```
┌──────────────────────────────────────────────────────────────────┐
│                      PRESENTATION LAYER                           │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐              │
│  │SplashScreen │  │ LoginScreen │  │RegisterScreen│              │
│  └──────┬──────┘  └──────┬──────┘  └──────┬──────┘              │
│         │                │                │                       │
│  ┌──────▼──────┐  ┌──────▼──────┐        │                       │
│  │  AuthBloc   │  │  LoginBloc  │◀───────┘                       │
│  │  (global)   │  │  (local)    │                                │
│  └──────┬──────┘  └──────┬──────┘                                │
└─────────┼────────────────┼───────────────────────────────────────┘
          │                │
          ▼                ▼
┌──────────────────────────────────────────────────────────────────┐
│                       DOMAIN LAYER                                │
│  ┌─────────────────┐  ┌─────────────────┐  ┌─────────────────┐  │
│  │LoginUseCase     │  │RegisterUseCase  │  │CheckAuthUseCase │  │
│  └────────┬────────┘  └────────┬────────┘  └────────┬────────┘  │
└───────────┼────────────────────┼────────────────────┼────────────┘
            │                    │                    │
            ▼                    ▼                    ▼
┌──────────────────────────────────────────────────────────────────┐
│                        DATA LAYER                                 │
│  ┌────────────────────────────────────────────────────────────┐  │
│  │                     AuthRepository                          │  │
│  └───────────────────────────┬────────────────────────────────┘  │
│                              │                                    │
│  ┌───────────────────────────▼────────────────────────────────┐  │
│  │                    AuthApiService                           │  │
│  └───────────────────────────┬────────────────────────────────┘  │
└──────────────────────────────┼───────────────────────────────────┘
                               │
                               ▼
                    ┌─────────────────────┐
                    │    Supabase Auth    │
                    └─────────────────────┘
```

## Archivos del Módulo

### Pantallas (Views)

| Archivo | Descripción |
|---------|-------------|
| `presentation/views/auth/splash_screen.dart` | Pantalla inicial que verifica sesión |
| `presentation/views/auth/login_screen.dart` | Pantalla de inicio de sesión |
| `presentation/views/auth/register_screen.dart` | Pantalla de registro |

### BLoCs

| Archivo | Alcance | Descripción |
|---------|---------|-------------|
| `presentation/blocs/auth/auth/auth_bloc.dart` | Global | Estado de autenticación de la app |
| `presentation/blocs/auth/auth/auth_event.dart` | - | Eventos del AuthBloc |
| `presentation/blocs/auth/auth/auth_state.dart` | - | Estados del AuthBloc |
| `presentation/blocs/auth/login/login_bloc.dart` | Local | Lógica del formulario de login |
| `presentation/blocs/auth/login/login_event.dart` | - | Eventos del LoginBloc |
| `presentation/blocs/auth/login/login_state.dart` | - | Estados del LoginBloc |

### Casos de Uso

| Archivo | Descripción |
|---------|-------------|
| `domain/usecases/auth/login_usecase.dart` | Lógica de inicio de sesión |
| `domain/usecases/auth/register_usecase.dart` | Lógica de registro |
| `domain/usecases/auth/logout_usecase.dart` | Lógica de cierre de sesión |
| `domain/usecases/auth/check_auth_status_usecase.dart` | Verificar estado de sesión |

### Repositorio y Servicio

| Archivo | Descripción |
|---------|-------------|
| `data/repositories/auth_repository.dart` | Abstracción de autenticación |
| `data/services/api/auth_api_service.dart` | Comunicación con Supabase Auth |

### Modelo

| Archivo | Descripción |
|---------|-------------|
| `data/models/user_model.dart` | Modelo de usuario |

## Flujos de Usuario

### 1. Verificación de Sesión (Splash)

```mermaid
sequenceDiagram
    participant App
    participant SplashScreen
    participant AuthBloc
    participant AuthRepository
    participant Supabase

    App->>SplashScreen: Iniciar
    SplashScreen->>AuthBloc: AuthCheckRequested
    AuthBloc->>AuthRepository: isAuthenticated()
    AuthRepository->>Supabase: getCurrentUser()

    alt Usuario autenticado
        Supabase-->>AuthRepository: User data
        AuthRepository-->>AuthBloc: true
        AuthBloc->>AuthBloc: emit(Authenticated)
        SplashScreen-->>App: Navegar a /home
    else Sin sesión
        Supabase-->>AuthRepository: null
        AuthRepository-->>AuthBloc: false
        AuthBloc->>AuthBloc: emit(Unauthenticated)
        SplashScreen-->>App: Navegar a /login
    end
```

### 2. Login con Email/Password

```mermaid
sequenceDiagram
    participant User
    participant LoginScreen
    participant LoginBloc
    participant AuthBloc
    participant AuthRepository
    participant Supabase

    User->>LoginScreen: Ingresa credenciales
    User->>LoginScreen: Presiona "Iniciar Sesión"
    LoginScreen->>LoginBloc: LoginSubmitted
    LoginBloc->>LoginBloc: emit(Loading)
    LoginBloc->>AuthRepository: signIn(email, password)
    AuthRepository->>Supabase: signInWithPassword()

    alt Credenciales válidas
        Supabase-->>AuthRepository: AuthResponse
        AuthRepository-->>LoginBloc: UserModel
        LoginBloc->>LoginBloc: emit(Success)
        LoginScreen->>AuthBloc: AuthLoginSucceeded
        AuthBloc->>AuthBloc: emit(Authenticated)
        LoginScreen-->>User: Navegar a /home
    else Credenciales inválidas
        Supabase-->>AuthRepository: AuthException
        AuthRepository-->>LoginBloc: throw Exception
        LoginBloc->>LoginBloc: emit(Failure)
        LoginScreen-->>User: Mostrar error
    end
```

### 3. Login con Google

```mermaid
sequenceDiagram
    participant User
    participant LoginScreen
    participant LoginBloc
    participant AuthRepository
    participant GoogleSignIn
    participant Supabase

    User->>LoginScreen: Presiona "Continuar con Google"
    LoginScreen->>LoginBloc: LoginWithGoogleRequested
    LoginBloc->>AuthRepository: signInWithGoogle()
    AuthRepository->>GoogleSignIn: signIn()
    GoogleSignIn-->>User: Ventana de selección de cuenta
    User->>GoogleSignIn: Selecciona cuenta
    GoogleSignIn-->>AuthRepository: GoogleSignInAccount + tokens
    AuthRepository->>Supabase: signInWithIdToken()
    Supabase-->>AuthRepository: AuthResponse
    AuthRepository->>Supabase: upsert(usuarios)
    AuthRepository-->>LoginBloc: UserModel
    LoginBloc->>LoginBloc: emit(Success)
    LoginScreen-->>User: Navegar a /home
```

### 4. Registro de Usuario

```mermaid
sequenceDiagram
    participant User
    participant RegisterScreen
    participant AuthRepository
    participant Supabase

    User->>RegisterScreen: Ingresa datos
    User->>RegisterScreen: Presiona "Registrarse"
    RegisterScreen->>AuthRepository: signUp(email, password, nombre)
    AuthRepository->>Supabase: signUp()
    Supabase->>Supabase: Trigger: crear perfil
    Supabase-->>AuthRepository: AuthResponse
    AuthRepository->>Supabase: upsert(usuarios) [backup]
    AuthRepository-->>RegisterScreen: UserModel
    RegisterScreen-->>User: Navegar a /login
```

## Estados del AuthBloc

```dart
enum AuthStatus {
  unknown,        // Estado inicial
  authenticated,  // Usuario con sesión activa
  unauthenticated // Sin sesión
}
```

### Diagrama de Estados

```mermaid
stateDiagram-v2
    [*] --> Unknown: App inicia
    Unknown --> Authenticated: Sesión válida
    Unknown --> Unauthenticated: Sin sesión
    Unauthenticated --> Authenticated: Login exitoso
    Authenticated --> Unauthenticated: Logout
```

## Estados del LoginBloc

```dart
enum LoginStatus {
  initial,  // Estado inicial del formulario
  loading,  // Procesando login
  success,  // Login exitoso
  failure   // Error de login
}
```

## Eventos

### AuthBloc Events

```dart
// Verificar estado de autenticación
AuthCheckRequested()

// Login exitoso (disparado por LoginBloc)
AuthLoginSucceeded()

// Solicitar cierre de sesión
AuthLogoutRequested()
```

### LoginBloc Events

```dart
// Cambio en campo email
LoginEmailChanged(String email)

// Cambio en campo password
LoginPasswordChanged(String password)

// Toggle visibilidad de password
LoginPasswordVisibilityToggled()

// Enviar formulario de login
LoginSubmitted()

// Solicitar login con Google
LoginWithGoogleRequested()

// Solicitar recuperación de contraseña
LoginPasswordResetRequested()

// Limpiar mensajes de error
LoginErrorCleared()
```

## Uso del Módulo

### Proveer AuthBloc (Global)

```dart
// En main.dart
MultiBlocProvider(
  providers: [
    BlocProvider<AuthBloc>(
      create: (_) => AuthBloc(),
    ),
  ],
  child: const MotoConnectApp(),
)
```

### Verificar Autenticación

```dart
// En cualquier widget
final authState = context.read<AuthBloc>().state;
if (authState.status == AuthStatus.authenticated) {
  // Usuario autenticado
}
```

### Cerrar Sesión

```dart
context.read<AuthBloc>().add(const AuthLogoutRequested());
```

### Usar LoginBloc Localmente

```dart
class LoginScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => LoginBloc(),
      child: const LoginForm(),
    );
  }
}
```

## Modelo de Usuario

```dart
class UserModel {
  final String id;          // UUID de Supabase
  final String email;       // Correo electrónico
  final String nombre;      // Nombre completo
  final String? modeloMoto; // Modelo de moto (opcional)
  final String? fotoPerfil; // URL de foto (opcional)
  final String? apodo;      // Apodo para grupos
  final int colorMapa;      // Color del marcador
}
```

## Manejo de Errores

### Mensajes de Error en Español

El `AuthApiService` traduce errores comunes:

| Error Original | Mensaje Mostrado |
|----------------|-----------------|
| Invalid login credentials | Correo o contraseña incorrectos |
| Email not confirmed | Por favor confirma tu correo electrónico |
| User already registered | Este correo ya está registrado |
| Password... | La contraseña debe tener al menos 6 caracteres |

### Ejemplo de Manejo

```dart
BlocListener<LoginBloc, LoginState>(
  listener: (context, state) {
    if (state.status == LoginStatus.failure) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(state.errorMessage ?? 'Error')),
      );
    }
  },
)
```

## Seguridad

### Almacenamiento de Sesión

Supabase Flutter maneja automáticamente:
- Tokens de sesión en almacenamiento seguro
- Refresh automático de tokens expirados
- Limpieza de sesión en logout

### Autenticación PKCE

```dart
// En supabase_config.dart
authOptions: const FlutterAuthClientOptions(
  authFlowType: AuthFlowType.pkce, // Más seguro
),
```

### Validaciones

- Email: Formato válido requerido
- Password: Mínimo 6 caracteres
- Nombre: Requerido en registro

## Testing

### Mock del AuthRepository

```dart
class MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  late AuthBloc authBloc;
  late MockAuthRepository mockRepo;

  setUp(() {
    mockRepo = MockAuthRepository();
    authBloc = AuthBloc(authRepository: mockRepo);
  });

  test('emits authenticated when session exists', () async {
    when(() => mockRepo.isAuthenticated())
        .thenAnswer((_) async => true);

    authBloc.add(const AuthCheckRequested());

    await expectLater(
      authBloc.stream,
      emitsInOrder([
        const AuthState.authenticated(),
      ]),
    );
  });
}
```

## Rutas Relacionadas

| Ruta | Pantalla | Descripción |
|------|----------|-------------|
| `/splash` | SplashScreen | Verificación inicial |
| `/login` | LoginScreen | Inicio de sesión |
| `/registro` | RegistroScreen | Registro de usuario |
| `/home` | HomeScreen | Destino post-login |

---

*Para configuración de Supabase Auth, ver [SUPABASE_SETUP.md](../setup/SUPABASE_SETUP.md)*
*Para configuración de Google Sign-In, ver [GOOGLE_CLOUD_SETUP.md](../setup/GOOGLE_CLOUD_SETUP.md)*
