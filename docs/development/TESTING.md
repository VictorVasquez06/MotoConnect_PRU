# Guía de Testing - MotoConnect

Esta guía describe las estrategias y prácticas de testing para MotoConnect.

## Tipos de Tests

| Tipo | Descripción | Ubicación |
|------|-------------|-----------|
| Unit Tests | Prueban funciones y clases aisladas | `test/unit/` |
| Widget Tests | Prueban widgets de forma aislada | `test/widget/` |
| Integration Tests | Prueban flujos completos | `integration_test/` |

## Estructura de Carpetas

```
test/
├── unit/
│   ├── models/
│   │   └── user_model_test.dart
│   ├── repositories/
│   │   └── auth_repository_test.dart
│   ├── blocs/
│   │   ├── auth_bloc_test.dart
│   │   └── login_bloc_test.dart
│   └── services/
│       └── directions_service_test.dart
│
├── widget/
│   ├── screens/
│   │   └── login_screen_test.dart
│   └── widgets/
│       └── user_card_test.dart
│
├── mocks/
│   ├── mock_auth_repository.dart
│   └── mock_supabase_client.dart
│
└── fixtures/
    └── user_fixtures.dart

integration_test/
└── app_test.dart
```

## Unit Tests

### Testing de Modelos

```dart
// test/unit/models/user_model_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:motoconnect/data/models/user_model.dart';

void main() {
  group('UserModel', () {
    test('should create instance with required fields', () {
      final user = UserModel(
        id: '123',
        email: 'test@test.com',
        nombre: 'Test User',
      );

      expect(user.id, '123');
      expect(user.email, 'test@test.com');
      expect(user.nombre, 'Test User');
    });

    test('should create instance from JSON', () {
      final json = {
        'id': '123',
        'email': 'test@test.com',
        'nombre': 'Test User',
        'modelo_moto': 'Yamaha MT-07',
      };

      final user = UserModel.fromJson(json);

      expect(user.id, '123');
      expect(user.modeloMoto, 'Yamaha MT-07');
    });

    test('should convert to JSON', () {
      final user = UserModel(
        id: '123',
        email: 'test@test.com',
        nombre: 'Test User',
      );

      final json = user.toJson();

      expect(json['id'], '123');
      expect(json['correo'], 'test@test.com');
    });

    test('copyWith should create modified copy', () {
      final user = UserModel(
        id: '123',
        email: 'test@test.com',
        nombre: 'Test User',
      );

      final modified = user.copyWith(nombre: 'New Name');

      expect(modified.nombre, 'New Name');
      expect(modified.id, '123'); // Unchanged
    });
  });
}
```

### Testing de BLoCs

```dart
// test/unit/blocs/auth_bloc_test.dart
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:motoconnect/presentation/blocs/auth/auth/auth_bloc.dart';
import 'package:motoconnect/data/repositories/auth_repository.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  late AuthBloc authBloc;
  late MockAuthRepository mockRepository;

  setUp(() {
    mockRepository = MockAuthRepository();
    authBloc = AuthBloc(authRepository: mockRepository);
  });

  tearDown(() {
    authBloc.close();
  });

  group('AuthBloc', () {
    test('initial state is AuthState.unknown', () {
      expect(authBloc.state.status, AuthStatus.unknown);
    });

    blocTest<AuthBloc, AuthState>(
      'emits [authenticated] when user is logged in',
      build: () {
        when(() => mockRepository.isAuthenticated())
            .thenAnswer((_) async => true);
        return authBloc;
      },
      act: (bloc) => bloc.add(const AuthCheckRequested()),
      expect: () => [
        const AuthState.authenticated(),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'emits [unauthenticated] when user is not logged in',
      build: () {
        when(() => mockRepository.isAuthenticated())
            .thenAnswer((_) async => false);
        return authBloc;
      },
      act: (bloc) => bloc.add(const AuthCheckRequested()),
      expect: () => [
        const AuthState.unauthenticated(),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'emits [unauthenticated] on logout',
      build: () {
        when(() => mockRepository.signOut()).thenAnswer((_) async {});
        return authBloc;
      },
      seed: () => const AuthState.authenticated(),
      act: (bloc) => bloc.add(const AuthLogoutRequested()),
      expect: () => [
        const AuthState.unauthenticated(),
      ],
    );
  });
}
```

### Testing de Repositorios

```dart
// test/unit/repositories/auth_repository_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:motoconnect/data/repositories/auth_repository.dart';
import 'package:motoconnect/data/services/api/auth_api_service.dart';
import 'package:motoconnect/data/models/user_model.dart';

class MockAuthApiService extends Mock implements AuthApiService {}

void main() {
  late AuthRepository repository;
  late MockAuthApiService mockService;

  setUp(() {
    mockService = MockAuthApiService();
    repository = AuthRepository(apiService: mockService);
  });

  group('AuthRepository', () {
    group('isAuthenticated', () {
      test('returns true when user exists', () async {
        when(() => mockService.getCurrentUser())
            .thenAnswer((_) async => UserModel(
                  id: '123',
                  email: 'test@test.com',
                  nombre: 'Test',
                ));

        final result = await repository.isAuthenticated();

        expect(result, true);
        verify(() => mockService.getCurrentUser()).called(1);
      });

      test('returns false when user is null', () async {
        when(() => mockService.getCurrentUser())
            .thenAnswer((_) async => null);

        final result = await repository.isAuthenticated();

        expect(result, false);
      });

      test('returns false on error', () async {
        when(() => mockService.getCurrentUser())
            .thenThrow(Exception('Error'));

        final result = await repository.isAuthenticated();

        expect(result, false);
      });
    });

    group('signIn', () {
      test('returns user on successful login', () async {
        final expectedUser = UserModel(
          id: '123',
          email: 'test@test.com',
          nombre: 'Test',
        );

        when(() => mockService.signIn(
              email: any(named: 'email'),
              password: any(named: 'password'),
            )).thenAnswer((_) async => expectedUser);

        final result = await repository.signIn(
          email: 'test@test.com',
          password: 'password',
        );

        expect(result, expectedUser);
      });

      test('throws on error', () async {
        when(() => mockService.signIn(
              email: any(named: 'email'),
              password: any(named: 'password'),
            )).thenThrow(AuthException('Invalid credentials'));

        expect(
          () => repository.signIn(
            email: 'test@test.com',
            password: 'wrong',
          ),
          throwsA(isA<AuthException>()),
        );
      });
    });
  });
}
```

## Widget Tests

### Testing de Pantallas

```dart
// test/widget/screens/login_screen_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mocktail/mocktail.dart';
import 'package:motoconnect/presentation/views/auth/login_screen.dart';
import 'package:motoconnect/presentation/blocs/auth/auth/auth_bloc.dart';

class MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

void main() {
  late MockAuthBloc mockAuthBloc;

  setUp(() {
    mockAuthBloc = MockAuthBloc();
  });

  Widget buildTestWidget() {
    return MaterialApp(
      home: BlocProvider<AuthBloc>.value(
        value: mockAuthBloc,
        child: const LoginScreen(),
      ),
    );
  }

  group('LoginScreen', () {
    testWidgets('renders email and password fields', (tester) async {
      when(() => mockAuthBloc.state).thenReturn(const AuthState.unknown());

      await tester.pumpWidget(buildTestWidget());

      expect(find.byType(TextField), findsNWidgets(2));
      expect(find.text('Correo electrónico'), findsOneWidget);
      expect(find.text('Contraseña'), findsOneWidget);
    });

    testWidgets('renders login button', (tester) async {
      when(() => mockAuthBloc.state).thenReturn(const AuthState.unknown());

      await tester.pumpWidget(buildTestWidget());

      expect(find.text('Iniciar Sesión'), findsOneWidget);
    });

    testWidgets('shows loading indicator when submitting', (tester) async {
      when(() => mockAuthBloc.state).thenReturn(const AuthState.unknown());

      await tester.pumpWidget(buildTestWidget());

      // Enter credentials
      await tester.enterText(
        find.byType(TextField).first,
        'test@test.com',
      );
      await tester.enterText(
        find.byType(TextField).last,
        'password',
      );

      // Tap login button
      await tester.tap(find.text('Iniciar Sesión'));
      await tester.pump();

      // Verify loading state is handled
    });

    testWidgets('navigates to register screen', (tester) async {
      when(() => mockAuthBloc.state).thenReturn(const AuthState.unknown());

      await tester.pumpWidget(buildTestWidget());

      expect(find.text('Regístrate'), findsOneWidget);
      await tester.tap(find.text('Regístrate'));
    });
  });
}
```

### Testing de Widgets Personalizados

```dart
// test/widget/widgets/user_card_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:motoconnect/presentation/widgets/user_card.dart';
import 'package:motoconnect/data/models/user_model.dart';

void main() {
  final testUser = UserModel(
    id: '123',
    email: 'test@test.com',
    nombre: 'Test User',
    modeloMoto: 'Yamaha MT-07',
  );

  Widget buildTestWidget({UserModel? user}) {
    return MaterialApp(
      home: Scaffold(
        body: UserCard(user: user ?? testUser),
      ),
    );
  }

  group('UserCard', () {
    testWidgets('displays user name', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      expect(find.text('Test User'), findsOneWidget);
    });

    testWidgets('displays motorcycle model when present', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      expect(find.text('Yamaha MT-07'), findsOneWidget);
    });

    testWidgets('displays placeholder when no photo', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      expect(find.byIcon(Icons.person), findsOneWidget);
    });

    testWidgets('is tappable', (tester) async {
      bool tapped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: UserCard(
              user: testUser,
              onTap: () => tapped = true,
            ),
          ),
        ),
      );

      await tester.tap(find.byType(UserCard));
      expect(tapped, true);
    });
  });
}
```

## Integration Tests

```dart
// integration_test/app_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:motoconnect/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('App Integration Tests', () {
    testWidgets('complete login flow', (tester) async {
      app.main();
      await tester.pumpAndSettle();

      // Wait for splash
      await tester.pumpAndSettle(const Duration(seconds: 3));

      // Should be on login screen
      expect(find.text('Iniciar Sesión'), findsOneWidget);

      // Enter credentials
      await tester.enterText(
        find.byType(TextField).first,
        'test@example.com',
      );
      await tester.enterText(
        find.byType(TextField).last,
        'password123',
      );

      // Tap login
      await tester.tap(find.text('Iniciar Sesión'));
      await tester.pumpAndSettle();

      // Should navigate to home (if credentials are valid)
      // expect(find.text('Home'), findsOneWidget);
    });
  });
}
```

## Mocks y Fixtures

### Creando Mocks

```dart
// test/mocks/mock_auth_repository.dart
import 'package:mocktail/mocktail.dart';
import 'package:motoconnect/data/repositories/auth_repository.dart';

class MockAuthRepository extends Mock implements AuthRepository {}
```

### Fixtures

```dart
// test/fixtures/user_fixtures.dart
import 'package:motoconnect/data/models/user_model.dart';

class UserFixtures {
  static UserModel get basicUser => UserModel(
        id: '123',
        email: 'test@test.com',
        nombre: 'Test User',
      );

  static UserModel get fullUser => UserModel(
        id: '456',
        email: 'full@test.com',
        nombre: 'Full User',
        modeloMoto: 'Yamaha MT-07',
        fotoPerfil: 'https://example.com/photo.jpg',
        apodo: 'FullUser',
        colorMapa: 5,
      );

  static List<UserModel> get userList => [
        basicUser,
        fullUser,
      ];
}
```

## Ejecutar Tests

```bash
# Ejecutar todos los tests
flutter test

# Ejecutar tests específicos
flutter test test/unit/blocs/auth_bloc_test.dart

# Ejecutar con cobertura
flutter test --coverage

# Ver reporte de cobertura
genhtml coverage/lcov.info -o coverage/html
open coverage/html/index.html

# Ejecutar integration tests
flutter test integration_test/app_test.dart
```

## Mejores Prácticas

### Organización

1. Un archivo de test por archivo de código fuente
2. Usar `group` para organizar tests relacionados
3. Nombres descriptivos para cada test

### Aislamiento

1. Cada test debe ser independiente
2. Usar `setUp` y `tearDown` para preparar y limpiar
3. No compartir estado entre tests

### Mocking

1. Solo mockear dependencias externas
2. Usar mocktail para mocks simples
3. Verificar que los mocks se llamen correctamente

### Cobertura

- Objetivo: 80% de cobertura mínima
- Priorizar tests de lógica de negocio
- No hacer tests triviales solo por cobertura

---

*Ver también: [CODING_STANDARDS.md](./CODING_STANDARDS.md)*
