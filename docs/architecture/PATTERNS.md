# Patrones y Convenciones — MotoConnect

## 1. BLoC Pattern

Todos los BLoCs siguen la estructura `Event → BLoC → State`:

```dart
// Evento
class EventosLoadRequested extends EventosEvent {}

// BLoC
class EventosBloc extends Bloc<EventosEvent, EventosState> {
  EventosBloc(this._getEventsUseCase) : super(EventosState.initial()) {
    on<EventosLoadRequested>(_onLoad);
  }

  Future<void> _onLoad(EventosLoadRequested event, Emitter<EventosState> emit) async {
    emit(state.copyWith(status: EventosStatus.loading));
    try {
      final eventos = await _getEventsUseCase.getUpcoming();
      emit(state.copyWith(status: EventosStatus.loaded, eventos: eventos));
    } catch (e) {
      emit(state.copyWith(status: EventosStatus.error, errorMessage: e.toString()));
    }
  }
}

// Estado
class EventosState extends Equatable {
  final EventosStatus status;
  final List<EventModel> eventos;
  final String? errorMessage;
  // ...
  EventosState copyWith({...}) => EventosState(...);
}
```

**Reglas:**
- Los estados extienden `Equatable` para comparación eficiente
- Siempre usar `copyWith` para emitir estados nuevos
- Un solo tipo de estado con `status` enum (no múltiples clases de estado)

---

## 2. Modelos de Datos

Todos los modelos son inmutables con el patrón estándar:

```dart
class EventModel {
  final String id;
  final String titulo;
  final DateTime fecha;  // non-null, siempre requerido
  final String? descripcion;  // nullable solo si puede ser null en BD

  const EventModel({required this.id, required this.titulo, required this.fecha, this.descripcion});

  factory EventModel.fromJson(Map<String, dynamic> json) => EventModel(
    id: json['id'] as String,
    titulo: json['titulo'] as String,
    fecha: DateTime.parse(json['fecha_hora'] as String),
    descripcion: json['descripcion'] as String?,
  );

  Map<String, dynamic> toJson() => {'id': id, 'titulo': titulo, ...};

  EventModel copyWith({String? id, String? titulo, ...}) => EventModel(
    id: id ?? this.id,
    titulo: titulo ?? this.titulo,
  );
}
```

**Reglas:**
- Campos `NOT NULL` en la BD → tipo no-nullable en Dart
- Campos nullable en BD → tipo nullable en Dart (`String?`)
- No usar `null-aware operators` en campos no-nullables (`?.`, `??`, `!`)
- Getters de conveniencia para aliases de campo (ej: `String get name => nombreRuta`)

---

## 3. Repositorios

Los repositorios solo delegan — no contienen lógica de negocio:

```dart
class EventRepository {
  final EventApiService _apiService;
  EventRepository(this._apiService);

  Future<List<EventModel>> getUpcomingEvents() => _apiService.getUpcomingEvents();
  Future<EventModel?> getEventById(String id) => _apiService.getEventById(id);
  Future<void> createEvent(Map<String, dynamic> data) => _apiService.createEvent(data);
}
```

---

## 4. Use Cases

Los Use Cases contienen la lógica de negocio y validan entradas:

```dart
class CreateEventUseCase {
  final EventRepository _eventRepository;
  final UserRepository _userRepository;

  Future<Either<String, EventModel>> execute({required String titulo, ...}) async {
    // 1. Validar
    if (titulo.trim().isEmpty) return const Left('El título es requerido');

    // 2. Obtener contexto (usuario actual)
    final userId = await _getCurrentUserId();
    if (userId == null) return const Left('Usuario no autenticado');

    // 3. Ejecutar
    try {
      final event = await _eventRepository.createEvent({...});
      return Right(event);
    } catch (e) {
      return Left('Error: $e');
    }
  }
}
```

**Patrón `Either<String, T>`** (con `dartz`): se usa en use cases que pueden fallar con mensajes de error legibles. Otros use cases simplemente lanzan excepciones que el BLoC captura.

---

## 5. Pantallas con BLoC

```dart
class EventosScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => EventosBloc(GetEventsUseCase(EventRepository(EventApiService())))
        ..add(EventosLoadRequested()),
      child: BlocBuilder<EventosBloc, EventosState>(
        builder: (context, state) {
          if (state.status == EventosStatus.loading) return const CircularProgressIndicator();
          if (state.status == EventosStatus.error) return Text(state.errorMessage ?? 'Error');
          return ListView(children: state.eventos.map((e) => EventCard(e)).toList());
        },
      ),
    );
  }
}
```

---

## 6. Supabase Realtime (Sesiones en Vivo)

Las pantallas que usan Supabase Realtime (streams) usan `StatefulWidget` con suscripciones directas:

```dart
class _MapaCompartidoState extends State<MapaCompartidoScreen> {
  RealtimeChannel? _channel;

  @override
  void initState() {
    super.initState();
    _channel = supabase
      .channel('ubicaciones:${widget.sesionId}')
      .onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'ubicaciones_tiempo_real',
        filter: PostgresChangeFilter(type: FilterType.eq, column: 'sesion_id', value: widget.sesionId),
        callback: (payload) => setState(() => _actualizarMarcador(payload)),
      )
      .subscribe();
  }

  @override
  void dispose() {
    _channel?.unsubscribe();
    super.dispose();
  }
}
```

---

## 7. Constantes en lugar de Strings Mágicos

```dart
// CORRECTO
supabase.from(ApiConstants.eventsTable).select();
Navigator.pushNamed(context, RouteConstants.events);

// INCORRECTO
supabase.from('eventos').select();
Navigator.pushNamed(context, '/eventos');
```

---

## 8. Navegación Nombrada

Todas las rutas están registradas en `main.dart` y sus nombres en `RouteConstants`:

```dart
// Navegar con argumentos
Navigator.pushNamed(context, '/evento-detalle', arguments: eventId);

// Recibir argumentos
final eventId = ModalRoute.of(context)!.settings.arguments as String;
```

---

## 9. Manejo de Errores en Pantalla

```dart
BlocListener<EventosBloc, EventosState>(
  listenWhen: (prev, curr) => curr.status == EventosStatus.error,
  listener: (context, state) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(state.errorMessage ?? 'Error desconocido')),
    );
  },
  child: ...,
)
```

---

## 10. Ciclo de Vida de Controladores en Diálogos

Los `TextEditingController` deben pertenecer al `StatefulWidget` que los usa, nunca crearlos fuera y pasarlos al diálogo:

```dart
// CORRECTO — el diálogo es dueño del controller
class _EditarPublicacionDialog extends StatefulWidget {...}
class _EditarPublicacionDialogState extends State<_EditarPublicacionDialog> {
  late final TextEditingController _controller;

  @override
  void initState() { super.initState(); _controller = TextEditingController(text: widget.contenido); }

  @override
  void dispose() { _controller.dispose(); super.dispose(); }
}
```
