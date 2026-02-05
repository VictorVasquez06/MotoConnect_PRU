part of 'events_bloc.dart';

/// Estados posibles de la pantalla de Eventos
enum EventsStatus {
  /// Estado inicial
  initial,

  /// Cargando lista de eventos
  loading,

  /// Eventos cargados correctamente
  success,

  /// Error al cargar eventos
  error,

  /// Cargando detalle de evento
  loadingDetail,

  /// Registrándose/cancelando registro
  processing,
}

/// Estado del EventsBloc
///
/// Representa el estado de la pantalla de Eventos.
class EventsState extends Equatable {
  const EventsState({
    this.status = EventsStatus.initial,
    this.events = const [],
    this.selectedEvent,
    this.errorMessage,
  });

  /// Estado actual
  final EventsStatus status;

  /// Lista de eventos
  final List<Event> events;

  /// Evento seleccionado (para detalle)
  final Event? selectedEvent;

  /// Mensaje de error (si existe)
  final String? errorMessage;

  /// Crea una copia del estado con los campos modificados
  EventsState copyWith({
    EventsStatus? status,
    List<Event>? events,
    Event? selectedEvent,
    String? errorMessage,
    bool clearError = false,
    bool clearSelectedEvent = false,
  }) {
    return EventsState(
      status: status ?? this.status,
      events: events ?? this.events,
      selectedEvent:
          clearSelectedEvent ? null : (selectedEvent ?? this.selectedEvent),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [status, events, selectedEvent, errorMessage];
}
