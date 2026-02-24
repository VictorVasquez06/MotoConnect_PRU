# Estándares de Código - MotoConnect

Este documento define los estándares de código para el proyecto MotoConnect.

## Principios Generales

1. **Legibilidad** - El código debe ser fácil de leer y entender
2. **Consistencia** - Seguir las mismas convenciones en todo el proyecto
3. **Simplicidad** - Preferir soluciones simples sobre complejas
4. **Mantenibilidad** - Escribir código que sea fácil de modificar

## Convenciones de Nombrado

### Archivos

```
snake_case.dart

# Ejemplos
user_model.dart
auth_bloc.dart
login_screen.dart
api_constants.dart
```

### Clases

```dart
// PascalCase
class UserModel {}
class AuthBloc {}
class LoginScreen {}
```

### Variables y Funciones

```dart
// camelCase
String userName;
bool isLoading;
void handleLogin() {}
Future<void> fetchData() {}
```

### Constantes

```dart
// camelCase o SCREAMING_SNAKE_CASE
const int maxRetries = 3;
const String API_BASE_URL = 'https://api.example.com';
static const String supabaseUrl = 'https://...';
```

### Campos Privados

```dart
// Prefijo underscore
String _privateField;
void _privateMethod() {}
```

### Enums

```dart
// PascalCase para enum, camelCase para valores
enum AuthStatus {
  unknown,
  authenticated,
  unauthenticated,
}
```

## Estructura de Archivos

### Orden de Imports

```dart
// 1. Dart core
import 'dart:async';
import 'dart:convert';

// 2. Flutter
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// 3. Packages externos (alfabético)
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

// 4. Imports del proyecto (relativos)
import '../models/user_model.dart';
import '../repositories/auth_repository.dart';
```

### Estructura de Clase

```dart
class ExampleClass {
  // 1. Campos estáticos
  static const String tag = 'ExampleClass';

  // 2. Campos finales de instancia
  final String _id;
  final String name;

  // 3. Campos mutables de instancia
  bool isActive = false;

  // 4. Constructores
  ExampleClass({
    required String id,
    required this.name,
  }) : _id = id;

  // 5. Factory constructors
  factory ExampleClass.fromJson(Map<String, dynamic> json) {
    return ExampleClass(
      id: json['id'] as String,
      name: json['name'] as String,
    );
  }

  // 6. Getters y Setters
  String get id => _id;

  // 7. Métodos públicos
  void doSomething() {}

  // 8. Métodos privados
  void _helperMethod() {}

  // 9. Override methods
  @override
  String toString() => 'ExampleClass($id, $name)';
}
```

## Documentación

### Clases

```dart
/// Modelo que representa un usuario en la aplicación.
///
/// Este modelo es inmutable y se usa para transferir datos
/// de usuario entre las capas de la aplicación.
///
/// Ejemplo:
/// ```dart
/// final user = UserModel(
///   id: 'abc123',
///   email: 'user@example.com',
///   nombre: 'Juan',
/// );
/// ```
class UserModel {
  // ...
}
```

### Métodos

```dart
/// Obtiene el perfil de usuario por ID.
///
/// [userId] - El ID único del usuario (UUID de Supabase).
///
/// Retorna [UserModel] si el usuario existe, o `null` si no se encuentra.
///
/// Lanza [Exception] si hay un error de red.
Future<UserModel?> getUserProfile(String userId) async {
  // ...
}
```

### Comentarios en Código

```dart
// Usar solo cuando el código no es autoexplicativo
void complexMethod() {
  // Validar que el usuario tenga permisos antes de continuar
  if (!hasPermissions) return;

  // TODO: Implementar caché para mejorar rendimiento
  fetchData();
}
```

## Patrones de Código

### Null Safety

```dart
// Usar ! solo cuando estés 100% seguro
final user = response.user!; // Solo si sabes que no es null

// Preferir null-aware operators
final name = user?.name ?? 'Desconocido';

// Usar required para parámetros obligatorios
void method({required String id}) {}
```

### Async/Await

```dart
// Preferir async/await sobre .then()
Future<void> loadData() async {
  try {
    final data = await repository.getData();
    // Procesar data
  } catch (e) {
    // Manejar error
  }
}

// Evitar
Future<void> loadDataBad() {
  return repository.getData().then((data) {
    // ...
  }).catchError((e) {
    // ...
  });
}
```

### Manejo de Errores

```dart
// Usar try-catch con tipos específicos
try {
  await api.call();
} on AuthException catch (e) {
  // Manejar error de auth
} on NetworkException catch (e) {
  // Manejar error de red
} catch (e) {
  // Manejar otros errores
  rethrow; // O re-lanzar si no puedes manejar
}
```

### Collections

```dart
// Usar colección literal
final list = <String>[];
final map = <String, int>{};
final set = <String>{};

// Usar spread operator
final combined = [...list1, ...list2];

// Usar collection-if y collection-for
final widgets = [
  if (showHeader) HeaderWidget(),
  for (final item in items) ItemWidget(item),
];
```

## Widgets

### Composición

```dart
// Preferir composición sobre herencia
class UserCard extends StatelessWidget {
  final UserModel user;

  const UserCard({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        children: [
          _buildHeader(),
          _buildContent(),
        ],
      ),
    );
  }

  Widget _buildHeader() => /* ... */;
  Widget _buildContent() => /* ... */;
}
```

### Const Constructors

```dart
// Usar const siempre que sea posible
const SizedBox(height: 16);
const EdgeInsets.all(16);
const Icon(Icons.home);

// En widgets personalizados
class MyWidget extends StatelessWidget {
  const MyWidget({super.key}); // Agregar const
}
```

### Keys

```dart
// Usar keys para listas dinámicas
ListView.builder(
  itemBuilder: (context, index) {
    final item = items[index];
    return ItemWidget(
      key: ValueKey(item.id), // Key única
      item: item,
    );
  },
);
```

## BLoC

### Eventos

```dart
// Usar sealed class para eventos
sealed class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

class LoginRequested extends AuthEvent {
  final String email;
  final String password;

  const LoginRequested({
    required this.email,
    required this.password,
  });

  @override
  List<Object?> get props => [email, password];
}
```

### Estados

```dart
// Usar clase base con copyWith
class AuthState extends Equatable {
  final AuthStatus status;
  final UserModel? user;
  final String? error;

  const AuthState({
    this.status = AuthStatus.unknown,
    this.user,
    this.error,
  });

  AuthState copyWith({
    AuthStatus? status,
    UserModel? user,
    String? error,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: user ?? this.user,
      error: error ?? this.error,
    );
  }

  @override
  List<Object?> get props => [status, user, error];
}
```

### Handlers

```dart
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc() : super(const AuthState()) {
    on<LoginRequested>(_onLoginRequested);
    on<LogoutRequested>(_onLogoutRequested);
  }

  // Métodos privados para handlers
  Future<void> _onLoginRequested(
    LoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(status: AuthStatus.loading));
    try {
      final user = await _repository.login(event.email, event.password);
      emit(state.copyWith(status: AuthStatus.authenticated, user: user));
    } catch (e) {
      emit(state.copyWith(status: AuthStatus.error, error: e.toString()));
    }
  }
}
```

## Modelos

### Inmutabilidad

```dart
class UserModel {
  final String id;
  final String email;
  final String nombre;

  // Todo final = inmutable
  const UserModel({
    required this.id,
    required this.email,
    required this.nombre,
  });

  // copyWith para crear copias modificadas
  UserModel copyWith({
    String? nombre,
    String? email,
  }) {
    return UserModel(
      id: id,
      email: email ?? this.email,
      nombre: nombre ?? this.nombre,
    );
  }
}
```

### Serialización

```dart
class UserModel {
  // ...

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as String,
      email: json['email'] as String? ?? json['correo'] as String? ?? '',
      nombre: json['nombre'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'correo': email,
      'nombre': nombre,
    };
  }
}
```

## Repositorios

### Inyección de Dependencias

```dart
class AuthRepository {
  final AuthApiService _apiService;

  // Permitir inyección para testing
  AuthRepository({AuthApiService? apiService})
      : _apiService = apiService ?? AuthApiService();

  Future<UserModel> login(String email, String password) async {
    return await _apiService.signIn(email: email, password: password);
  }
}
```

### Manejo de Errores

```dart
Future<UserModel?> getCurrentUser() async {
  try {
    return await _apiService.getCurrentUser();
  } catch (e) {
    // Log error
    print('Error getting current user: $e');
    return null;
  }
}

Future<UserModel> login(String email, String password) async {
  try {
    return await _apiService.signIn(email: email, password: password);
  } catch (e) {
    rethrow; // Re-lanzar para que el BLoC maneje
  }
}
```

## Análisis y Linting

### analysis_options.yaml

```yaml
include: package:flutter_lints/flutter.yaml

linter:
  rules:
    - prefer_const_constructors
    - prefer_const_declarations
    - prefer_final_fields
    - prefer_final_locals
    - avoid_print
    - require_trailing_commas
```

### Comandos

```bash
# Analizar código
flutter analyze

# Formatear código
dart format lib/

# Verificar antes de commit
flutter analyze && dart format --set-exit-if-changed lib/
```

---

*Ver también: [CONTRIBUTING.md](../CONTRIBUTING.md)*
