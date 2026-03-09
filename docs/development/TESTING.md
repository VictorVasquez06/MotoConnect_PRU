# Testing — MotoConnect

## Estado Actual

El proyecto actualmente no tiene tests escritos. Esta guía define la estrategia recomendada para añadirlos.

---

## Estrategia de Testing

### 1. Unit Tests — Use Cases y Modelos

Los Use Cases son el mejor punto de inicio para tests porque:
- No dependen de Flutter (lógica pura)
- Tienen dependencias inyectables (repositorios)
- Contienen las reglas de negocio críticas

```dart
// test/domain/usecases/events/create_event_usecase_test.dart
void main() {
  late CreateEventUseCase useCase;
  late MockEventRepository mockEventRepo;
  late MockUserRepository mockUserRepo;

  setUp(() {
    mockEventRepo = MockEventRepository();
    mockUserRepo = MockUserRepository();
    useCase = CreateEventUseCase(mockEventRepo, mockUserRepo);
  });

  test('retorna error si el título está vacío', () async {
    final result = await useCase.execute(titulo: '', fecha: DateTime.now());
    expect(result.isLeft(), true);
  });

  test('crea evento correctamente', () async {
    when(mockUserRepo.getCurrentUser()).thenAnswer((_) async => mockUser);
    when(mockEventRepo.createEvent(any)).thenAnswer((_) async => mockEvent);

    final result = await useCase.execute(titulo: 'Rodada', fecha: DateTime.now());
    expect(result.isRight(), true);
  });
}
```

### 2. Unit Tests — Modelos

```dart
// test/data/models/event_model_test.dart
void main() {
  test('fromJson parsea correctamente', () {
    final json = {
      'id': 'uuid-123',
      'titulo': 'Rodada nocturna',
      'fecha_hora': '2026-04-01T20:00:00Z',
      'creado_por': 'user-uuid',
      'is_public': true,
      'participants_count': 5,
      'estado': 'activo',
    };

    final event = EventModel.fromJson(json);
    expect(event.titulo, 'Rodada nocturna');
    expect(event.isPublic, true);
    expect(event.fecha, DateTime.parse('2026-04-01T20:00:00Z'));
  });
}
```

### 3. Widget Tests — Pantallas Clave

```dart
// test/presentation/views/events/events_screen_test.dart
void main() {
  testWidgets('muestra CircularProgressIndicator mientras carga', (tester) async {
    final bloc = MockEventosBloc();
    when(() => bloc.state).thenReturn(EventosState(status: EventosStatus.loading));

    await tester.pumpWidget(
      BlocProvider<EventosBloc>.value(
        value: bloc,
        child: const MaterialApp(home: EventosScreen()),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}
```

---

## Ejecutar Tests

```bash
# Todos los tests
flutter test

# Con cobertura
flutter test --coverage

# Test específico
flutter test test/domain/usecases/events/create_event_usecase_test.dart
```

---

## Dependencias para Testing

Agregar en `pubspec.yaml`:
```yaml
dev_dependencies:
  flutter_test:
    sdk: flutter
  mocktail: ^1.0.0       # Mocks sin codegen
  bloc_test: ^9.1.0      # Testing de BLoCs
```

---

## Prioridad de Tests

1. **Alta:** Use Cases de eventos, grupos, autenticación
2. **Media:** Modelos (fromJson/toJson), BLoCs críticos
3. **Baja:** Widget tests de pantallas simples
