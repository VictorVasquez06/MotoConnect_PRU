# Módulo de Eventos - MotoConnect

## Descripción

El módulo de eventos permite a los usuarios descubrir, crear y participar en eventos de motociclismo como rodadas, encuentros y competencias.

## Características

- Listado de eventos próximos
- Creación de eventos propios
- Inscripción a eventos
- Detalle de evento con mapa
- Estados de participación
- Filtros por fecha y ubicación
- Eventos públicos y privados (por grupo)

## Archivos del Módulo

### Pantallas

| Archivo | Descripción |
|---------|-------------|
| `presentation/views/events/events_screen.dart` | Listado de eventos |
| `presentation/views/events/event_detail_screen.dart` | Detalle de evento |
| `presentation/views/events/create_event_screen.dart` | Crear evento |

### BLoC

| Archivo | Descripción |
|---------|-------------|
| `presentation/blocs/events/events_bloc.dart` | Lógica de eventos |
| `presentation/blocs/events/events_event.dart` | Eventos del BLoC |
| `presentation/blocs/events/events_state.dart` | Estados del BLoC |

### Casos de Uso

| Archivo | Descripción |
|---------|-------------|
| `domain/usecases/events/get_events_usecase.dart` | Obtener eventos |
| `domain/usecases/events/get_event_details_usecase.dart` | Detalle de evento |
| `domain/usecases/events/create_event_usecase.dart` | Crear evento |
| `domain/usecases/events/join_event_usecase.dart` | Unirse a evento |

### Repositorio y Servicio

| Archivo | Descripción |
|---------|-------------|
| `data/repositories/event_repository.dart` | Abstracción de eventos |
| `data/services/api/event_api_service.dart` | Comunicación con Supabase |

### Modelos

| Archivo | Descripción |
|---------|-------------|
| `data/models/event_model.dart` | Modelo de evento |
| `data/models/event_participant_model.dart` | Modelo de participante |

## Modelo de Datos

### Event

```dart
class Event {
  final String id;
  final String createdBy;          // ID del organizador
  final String titulo;
  final String? descripcion;
  final DateTime fechaHora;
  final String puntoEncuentro;     // Nombre del lugar
  final double? puntoEncuentroLat;
  final double? puntoEncuentroLng;
  final String? destino;           // Nombre del destino
  final double? destinoLat;
  final double? destinoLng;
  final String? fotoUrl;
  final String? grupoId;           // Si es evento de grupo
  final String? grupoNombre;       // Nombre del grupo
  final bool isPublic;
  final DateTime createdAt;
}
```

### EventParticipantModel

```dart
class EventParticipantModel {
  final String id;
  final String eventoId;
  final String usuarioId;
  final EstadoAsistencia estado;
  final DateTime fechaRegistro;

  // Datos del usuario (join)
  final String? nombreUsuario;
  final String? apodo;
  final String? fotoPerfilUrl;
}

enum EstadoAsistencia {
  confirmado,
  pendiente,
  cancelado,
}
```

## Estados del EventsBloc

```dart
abstract class EventsState {}

class EventsInitial extends EventsState {}

class EventsLoading extends EventsState {}

class EventsLoaded extends EventsState {
  final List<Event> events;
  final List<Event> myEvents;
  final List<Event> joinedEvents;
}

class EventDetailLoaded extends EventsState {
  final Event event;
  final List<EventParticipantModel> participants;
  final bool isUserJoined;
  final bool isUserCreator;
}

class EventCreated extends EventsState {
  final Event event;
}

class EventsError extends EventsState {
  final String message;
}
```

## Eventos del EventsBloc

```dart
abstract class EventsEvent {}

class LoadEvents extends EventsEvent {}

class LoadEventDetail extends EventsEvent {
  final String eventId;
}

class CreateEvent extends EventsEvent {
  final String titulo;
  final String descripcion;
  final DateTime fechaHora;
  final String puntoEncuentro;
  final double? lat;
  final double? lng;
  final String? destino;
  final String? fotoUrl;
  final String? grupoId;
  final bool isPublic;
}

class JoinEvent extends EventsEvent {
  final String eventId;
}

class LeaveEvent extends EventsEvent {
  final String eventId;
}

class UpdateAttendanceStatus extends EventsEvent {
  final String eventId;
  final EstadoAsistencia estado;
}

class DeleteEvent extends EventsEvent {
  final String eventId;
}

class SearchEvents extends EventsEvent {
  final String query;
}

class FilterEventsByDate extends EventsEvent {
  final DateTime startDate;
  final DateTime endDate;
}
```

## Flujos de Usuario

### 1. Ver Eventos

```mermaid
sequenceDiagram
    participant User
    participant EventsScreen
    participant EventsBloc
    participant EventRepository
    participant Supabase

    User->>EventsScreen: Abre pantalla
    EventsScreen->>EventsBloc: LoadEvents
    EventsBloc->>EventRepository: getUpcomingEvents()
    EventRepository->>Supabase: SELECT from eventos
    Supabase-->>EventRepository: List<Event>
    EventRepository-->>EventsBloc: events
    EventsBloc->>EventsBloc: emit(EventsLoaded)
    EventsScreen-->>User: Mostrar lista de eventos
```

### 2. Unirse a Evento

```mermaid
sequenceDiagram
    participant User
    participant EventDetail
    participant EventsBloc
    participant EventRepository
    participant Supabase

    User->>EventDetail: Presiona "Unirse"
    EventDetail->>EventsBloc: JoinEvent(eventId)
    EventsBloc->>EventRepository: joinEvent(eventId, userId)
    EventRepository->>Supabase: INSERT participantes_eventos
    Supabase-->>EventRepository: Success
    EventRepository-->>EventsBloc: Success
    EventsBloc->>EventsBloc: Actualizar lista
    EventDetail-->>User: Botón cambia a "Inscrito"
```

### 3. Crear Evento

```mermaid
sequenceDiagram
    participant User
    participant CreateEvent
    participant EventsBloc
    participant EventRepository
    participant Storage
    participant Supabase

    User->>CreateEvent: Completa formulario
    User->>CreateEvent: Selecciona ubicación
    User->>CreateEvent: Sube foto (opcional)
    User->>CreateEvent: Presiona "Crear"

    alt Con foto
        CreateEvent->>Storage: upload(foto)
        Storage-->>CreateEvent: fotoUrl
    end

    CreateEvent->>EventsBloc: CreateEvent(datos)
    EventsBloc->>EventRepository: createEvent(datos)
    EventRepository->>Supabase: INSERT eventos
    Supabase-->>EventRepository: Event
    EventRepository-->>EventsBloc: event
    EventsBloc->>EventsBloc: emit(EventCreated)
    CreateEvent-->>User: Navegar a detalle
```

## UI del Módulo

### Card de Evento

```dart
Card(
  child: Column(
    children: [
      // Imagen del evento
      if (event.fotoUrl != null)
        Image.network(event.fotoUrl!, height: 150, fit: BoxFit.cover),

      Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Título
            Text(event.titulo, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),

            SizedBox(height: 8),

            // Fecha y hora
            Row(
              children: [
                Icon(Icons.calendar_today, size: 16),
                SizedBox(width: 8),
                Text(DateFormat('dd MMM yyyy - HH:mm').format(event.fechaHora)),
              ],
            ),

            SizedBox(height: 4),

            // Ubicación
            Row(
              children: [
                Icon(Icons.location_on, size: 16),
                SizedBox(width: 8),
                Text(event.puntoEncuentro),
              ],
            ),

            // Badge de grupo (si aplica)
            if (event.grupoNombre != null)
              Chip(label: Text(event.grupoNombre!)),
          ],
        ),
      ),
    ],
  ),
)
```

### Pantalla de Detalle

```dart
Scaffold(
  body: CustomScrollView(
    slivers: [
      // Header con imagen
      SliverAppBar(
        expandedHeight: 200,
        flexibleSpace: FlexibleSpaceBar(
          background: event.fotoUrl != null
            ? Image.network(event.fotoUrl!, fit: BoxFit.cover)
            : Container(color: Colors.orange),
        ),
      ),

      SliverToBoxAdapter(
        child: Column(
          children: [
            // Información del evento
            EventInfoSection(event: event),

            // Mapa con ubicación
            if (event.puntoEncuentroLat != null)
              EventMapSection(
                lat: event.puntoEncuentroLat!,
                lng: event.puntoEncuentroLng!,
              ),

            // Lista de participantes
            ParticipantsSection(participants: participants),
          ],
        ),
      ),
    ],
  ),

  // Botón de acción
  bottomNavigationBar: Container(
    padding: EdgeInsets.all(16),
    child: isUserJoined
      ? ElevatedButton(
          onPressed: () => bloc.add(LeaveEvent(event.id)),
          child: Text('Cancelar inscripción'),
          style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
        )
      : ElevatedButton(
          onPressed: () => bloc.add(JoinEvent(event.id)),
          child: Text('Unirse al evento'),
        ),
  ),
)
```

### Formulario de Creación

```dart
Form(
  child: Column(
    children: [
      // Título
      TextFormField(
        decoration: InputDecoration(labelText: 'Título del evento'),
        validator: (v) => v!.isEmpty ? 'Requerido' : null,
      ),

      // Descripción
      TextFormField(
        decoration: InputDecoration(labelText: 'Descripción'),
        maxLines: 3,
      ),

      // Fecha y hora
      ListTile(
        leading: Icon(Icons.calendar_today),
        title: Text('Fecha y hora'),
        subtitle: Text(DateFormat('dd/MM/yyyy HH:mm').format(_selectedDate)),
        onTap: () => _selectDateTime(),
      ),

      // Punto de encuentro
      LocationSearchField(
        labelText: 'Punto de encuentro',
        onPlaceSelected: (place) => _setMeetingPoint(place),
      ),

      // Destino (opcional)
      LocationSearchField(
        labelText: 'Destino (opcional)',
        onPlaceSelected: (place) => _setDestination(place),
      ),

      // Foto
      ImagePickerButton(
        onImageSelected: (file) => _setEventImage(file),
      ),

      // Evento público/privado
      SwitchListTile(
        title: Text('Evento público'),
        subtitle: Text('Visible para todos los usuarios'),
        value: _isPublic,
        onChanged: (v) => setState(() => _isPublic = v),
      ),

      // Botón crear
      ElevatedButton(
        onPressed: _createEvent,
        child: Text('Crear evento'),
      ),
    ],
  ),
)
```

## Tabla de Base de Datos

```sql
-- Tabla de eventos
CREATE TABLE eventos (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    creado_por UUID NOT NULL REFERENCES usuarios(id),
    titulo TEXT NOT NULL,
    descripcion TEXT,
    fecha_hora TIMESTAMP WITH TIME ZONE NOT NULL,
    punto_encuentro TEXT NOT NULL,
    punto_encuentro_lat DOUBLE PRECISION,
    punto_encuentro_lng DOUBLE PRECISION,
    destino TEXT,
    destino_lat DOUBLE PRECISION,
    destino_lng DOUBLE PRECISION,
    foto_url TEXT,
    grupo_id UUID REFERENCES grupos_ruta(id),
    is_public BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Tabla de participantes
CREATE TABLE participantes_eventos (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    evento_id UUID NOT NULL REFERENCES eventos(id) ON DELETE CASCADE,
    usuario_id UUID NOT NULL REFERENCES usuarios(id) ON DELETE CASCADE,
    estado TEXT DEFAULT 'confirmado',
    fecha_registro TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(evento_id, usuario_id)
);
```

## Métodos del EventApiService

| Método | Descripción |
|--------|-------------|
| `getEvents()` | Todos los eventos |
| `getEventById(id)` | Evento específico |
| `createEvent(...)` | Crear evento |
| `updateEvent(...)` | Actualizar evento |
| `deleteEvent(id)` | Eliminar evento |
| `joinEvent(eventId, userId)` | Unirse a evento |
| `leaveEvent(eventId, userId)` | Salir de evento |
| `getEventParticipants(eventId)` | Participantes |
| `getEventParticipantsDetailed(eventId)` | Con info de usuario |
| `isUserJoined(eventId, userId)` | Verificar inscripción |
| `getUpcomingEvents()` | Eventos futuros |
| `getPastEvents()` | Eventos pasados |
| `getEventsByUser(userId)` | Eventos creados por usuario |
| `getEventsUserJoined(userId)` | Eventos donde participa |
| `searchEvents(query)` | Buscar eventos |
| `getEventsByDateRange(start, end)` | Por rango de fechas |

## Rutas de Navegación

| Ruta | Pantalla |
|------|----------|
| `/eventos` | EventsScreen |

---

*Ver también: [GRUPOS.md](./GRUPOS.md) para eventos de grupo*
