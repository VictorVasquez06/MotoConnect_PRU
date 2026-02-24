# Guía de Contribución - MotoConnect

Gracias por tu interés en contribuir a MotoConnect. Esta guía te ayudará a entender cómo contribuir efectivamente al proyecto.

## Tabla de Contenidos

- [Código de Conducta](#código-de-conducta)
- [Cómo Contribuir](#cómo-contribuir)
- [Configuración del Entorno](#configuración-del-entorno)
- [Estándares de Código](#estándares-de-código)
- [Proceso de Pull Request](#proceso-de-pull-request)
- [Convención de Commits](#convención-de-commits)
- [Estructura de Branches](#estructura-de-branches)

## Código de Conducta

- Sé respetuoso con otros contribuidores
- Acepta críticas constructivas
- Enfócate en lo mejor para la comunidad
- Muestra empatía hacia otros miembros

## Cómo Contribuir

### Reportar Bugs

1. Verifica que el bug no haya sido reportado previamente
2. Crea un issue con:
   - Título descriptivo
   - Pasos para reproducir
   - Comportamiento esperado vs actual
   - Capturas de pantalla si aplica
   - Versión de Flutter y dispositivo

### Sugerir Mejoras

1. Verifica que no exista una sugerencia similar
2. Describe claramente la mejora
3. Explica por qué sería útil
4. Incluye mockups si es posible

### Contribuir Código

1. Fork el repositorio
2. Crea una branch desde `MotoConnectV2`
3. Implementa los cambios
4. Escribe/actualiza tests
5. Crea un Pull Request

## Configuración del Entorno

```bash
# 1. Fork y clonar
git clone https://github.com/tu-usuario/motoconnect.git
cd motoconnect

# 2. Agregar upstream
git remote add upstream https://github.com/original/motoconnect.git

# 3. Instalar dependencias
flutter pub get

# 4. Crear branch
git checkout -b feature/mi-feature

# 5. Configurar credenciales (ver docs/setup/)
```

## Estándares de Código

### Nombrado

| Elemento | Convención | Ejemplo |
|----------|------------|---------|
| Clases | PascalCase | `UserModel`, `AuthBloc` |
| Archivos | snake_case | `user_model.dart`, `auth_bloc.dart` |
| Variables | camelCase | `userName`, `isLoading` |
| Constantes | lowerCamelCase o SCREAMING_SNAKE | `apiTimeout`, `MAX_RETRIES` |
| Funciones/Métodos | camelCase | `getUserProfile()`, `handleLogin()` |
| Parámetros nombrados | camelCase | `required String userId` |

### Estructura de Archivos

```dart
// 1. Documentación del archivo
/// Descripción del archivo
///
/// Explicación adicional si es necesario
library;

// 2. Imports (ordenados)
import 'dart:async';                    // Dart core
import 'package:flutter/material.dart'; // Flutter
import 'package:flutter_bloc/flutter_bloc.dart'; // Packages externos
import '../models/user_model.dart';      // Imports relativos

// 3. Partes (si usa part/part of)
part 'auth_event.dart';
part 'auth_state.dart';

// 4. Constantes
const int _maxRetries = 3;

// 5. Clases
class MyClass {
  // 5.1 Campos estáticos
  static const String tag = 'MyClass';

  // 5.2 Campos de instancia
  final String _privateField;
  String publicField;

  // 5.3 Constructor(es)
  MyClass({required String privateField})
      : _privateField = privateField;

  // 5.4 Getters/Setters
  String get value => _privateField;

  // 5.5 Métodos públicos
  void publicMethod() {}

  // 5.6 Métodos privados
  void _privateMethod() {}
}
```

### Documentación

```dart
/// Breve descripción de la clase.
///
/// Descripción más detallada si es necesaria.
/// Puede incluir ejemplos de uso:
///
/// ```dart
/// final user = UserModel(id: '123', email: 'test@test.com');
/// ```
class UserModel {
  /// ID único del usuario.
  ///
  /// Este es el UUID generado por Supabase.
  final String id;

  /// Crea una instancia de [UserModel].
  ///
  /// [id] - Identificador único del usuario.
  /// [email] - Correo electrónico del usuario.
  UserModel({required this.id, required this.email});
}
```

### BLoC

Sigue la estructura estándar:

```
blocs/
└── feature/
    ├── feature_bloc.dart    # BLoC principal
    ├── feature_event.dart   # Eventos (sealed class)
    └── feature_state.dart   # Estados (sealed class o enum)
```

```dart
// feature_event.dart
sealed class FeatureEvent extends Equatable {
  const FeatureEvent();
  @override
  List<Object?> get props => [];
}

class LoadFeature extends FeatureEvent {
  final String id;
  const LoadFeature(this.id);
  @override
  List<Object?> get props => [id];
}

// feature_state.dart
sealed class FeatureState extends Equatable {
  const FeatureState();
  @override
  List<Object?> get props => [];
}

class FeatureInitial extends FeatureState {}
class FeatureLoading extends FeatureState {}
class FeatureLoaded extends FeatureState {
  final Data data;
  const FeatureLoaded(this.data);
  @override
  List<Object?> get props => [data];
}
```

### Widgets

```dart
// Widget Stateless preferido cuando es posible
class MyWidget extends StatelessWidget {
  const MyWidget({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Container();
  }
}

// StatefulWidget cuando se necesita estado local
class MyStatefulWidget extends StatefulWidget {
  const MyStatefulWidget({super.key});

  @override
  State<MyStatefulWidget> createState() => _MyStatefulWidgetState();
}

class _MyStatefulWidgetState extends State<MyStatefulWidget> {
  // Controllers se declaran aquí
  late TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container();
  }
}
```

## Proceso de Pull Request

### Antes de Crear el PR

1. **Sincroniza con upstream**:
   ```bash
   git fetch upstream
   git rebase upstream/MotoConnectV2
   ```

2. **Ejecuta el análisis**:
   ```bash
   flutter analyze
   ```

3. **Formatea el código**:
   ```bash
   dart format lib/
   ```

4. **Ejecuta tests**:
   ```bash
   flutter test
   ```

### Creando el PR

1. Usa un título descriptivo
2. Completa la plantilla del PR:
   - Descripción de cambios
   - Screenshots (si hay cambios UI)
   - Tipo de cambio (bug fix, feature, etc.)
   - Checklist de verificación

### Plantilla de PR

```markdown
## Descripción
Breve descripción de los cambios.

## Tipo de Cambio
- [ ] Bug fix
- [ ] Nueva funcionalidad
- [ ] Cambio que rompe compatibilidad (breaking change)
- [ ] Documentación

## Screenshots
(Si aplica)

## Checklist
- [ ] El código sigue los estándares del proyecto
- [ ] He agregado/actualizado tests
- [ ] He actualizado la documentación
- [ ] Los tests pasan localmente
- [ ] He revisado mi propio código
```

## Convención de Commits

Usamos [Conventional Commits](https://www.conventionalcommits.org/):

```
<tipo>(<alcance>): <descripción>

[cuerpo opcional]

[pie opcional]
```

### Tipos

| Tipo | Descripción |
|------|-------------|
| `feat` | Nueva funcionalidad |
| `fix` | Corrección de bug |
| `docs` | Cambios en documentación |
| `style` | Formateo, sin cambios en lógica |
| `refactor` | Refactorización de código |
| `test` | Agregar o modificar tests |
| `chore` | Cambios en build, CI, dependencias |

### Alcances

| Alcance | Descripción |
|---------|-------------|
| `auth` | Autenticación |
| `routes` | Rutas y navegación |
| `events` | Eventos |
| `community` | Comunidad/Posts |
| `talleres` | Talleres |
| `grupos` | Grupos |
| `profile` | Perfil |
| `core` | Núcleo/Configuración |
| `ui` | Interfaz de usuario |

### Ejemplos

```bash
# Nueva funcionalidad
feat(routes): agregar soporte para waypoints

# Bug fix
fix(auth): corregir error de login con Google

# Documentación
docs(readme): actualizar instrucciones de instalación

# Refactorización
refactor(auth): migrar de Provider a BLoC

# Cambio que rompe compatibilidad
feat(api)!: cambiar estructura de respuesta de eventos

BREAKING CHANGE: El endpoint /eventos ahora retorna un objeto diferente
```

## Estructura de Branches

```
main
│
├── MotoConnectV2 (desarrollo principal)
│   │
│   ├── feature/nombre-feature
│   ├── fix/descripcion-bug
│   ├── docs/descripcion
│   └── refactor/descripcion
│
└── release/v1.0.0
```

### Convención de Nombres

| Tipo | Formato | Ejemplo |
|------|---------|---------|
| Feature | `feature/descripcion-corta` | `feature/google-signin` |
| Bug fix | `fix/descripcion-corta` | `fix/login-error` |
| Docs | `docs/descripcion` | `docs/api-documentation` |
| Refactor | `refactor/descripcion` | `refactor/bloc-migration` |

## Revisión de Código

### Como Autor

- Responde a todos los comentarios
- Haz los cambios solicitados o explica por qué no
- Mantén los commits limpios (squash si es necesario)
- Pide re-review cuando termines los cambios

### Como Revisor

- Sé constructivo y respetuoso
- Explica el "por qué", no solo el "qué"
- Aprueba cuando estés satisfecho
- No bloquees por preferencias personales menores

## Recursos Adicionales

- [Documentación de Flutter](https://flutter.dev/docs)
- [Documentación de BLoC](https://bloclibrary.dev/)
- [Documentación de Supabase](https://supabase.com/docs)
- [Guía de Estilo de Dart](https://dart.dev/guides/language/effective-dart)

---

*Si tienes preguntas, no dudes en crear un issue o contactar a los mantenedores.*
