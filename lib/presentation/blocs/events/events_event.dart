part of 'events_bloc.dart';

/// Eventos del EventsBloc
///
/// Define las acciones que pueden ocurrir en la pantalla de Eventos.
sealed class EventsEvent extends Equatable {
  const EventsEvent();

  @override
  List<Object?> get props => [];
}

/// Cargar lista de eventos
class EventsLoadRequested extends EventsEvent {
  const EventsLoadRequested();
}

/// Refrescar lista de eventos
class EventsRefreshRequested extends EventsEvent {
  const EventsRefreshRequested();
}

/// Cargar detalle de un evento
class EventDetailLoadRequested extends EventsEvent {
  const EventDetailLoadRequested(this.eventId);

  final String eventId;

  @override
  List<Object?> get props => [eventId];
}

/// Registrarse en un evento
class EventRegisterRequested extends EventsEvent {
  const EventRegisterRequested(this.eventId);

  final String eventId;

  @override
  List<Object?> get props => [eventId];
}

/// Cancelar registro en un evento
class EventUnregisterRequested extends EventsEvent {
  const EventUnregisterRequested(this.eventId);

  final String eventId;

  @override
  List<Object?> get props => [eventId];
}

/// Limpiar evento seleccionado
class EventSelectionCleared extends EventsEvent {
  const EventSelectionCleared();
}

/// Limpiar mensaje de error
class EventsErrorCleared extends EventsEvent {
  const EventsErrorCleared();
}
