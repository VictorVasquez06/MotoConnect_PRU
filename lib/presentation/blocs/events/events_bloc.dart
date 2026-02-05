import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../data/models/event_model.dart';
import '../../../data/repositories/event_repository.dart';
import '../../../core/config/supabase_config.dart';

part 'events_event.dart';
part 'events_state.dart';

/// EventsBloc - Gestiona el estado de la pantalla de Eventos
///
/// Este BLoC reemplaza a EventsViewModel.
/// Es responsable de:
/// - Cargar lista de eventos
/// - Cargar detalles de un evento
/// - Registrar/cancelar registro en eventos
/// - Gestionar estados de carga y errores
class EventsBloc extends Bloc<EventsEvent, EventsState> {
  EventsBloc({
    EventRepository? eventRepository,
  })  : _eventRepository = eventRepository ?? EventRepository(),
        super(const EventsState()) {
    on<EventsLoadRequested>(_onLoadRequested);
    on<EventsRefreshRequested>(_onRefreshRequested);
    on<EventDetailLoadRequested>(_onDetailLoadRequested);
    on<EventRegisterRequested>(_onRegisterRequested);
    on<EventUnregisterRequested>(_onUnregisterRequested);
    on<EventSelectionCleared>(_onSelectionCleared);
    on<EventsErrorCleared>(_onErrorCleared);
  }

  final EventRepository _eventRepository;

  // Getter para evaluación perezosa de Supabase
  SupabaseClient get _supabase => SupabaseConfig.client;

  /// Carga la lista de eventos próximos
  Future<void> _onLoadRequested(
    EventsLoadRequested event,
    Emitter<EventsState> emit,
  ) async {
    emit(state.copyWith(status: EventsStatus.loading));

    try {
      final events = await _eventRepository.getUpcomingEvents();
      emit(state.copyWith(
        status: EventsStatus.success,
        events: events,
        clearError: true,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: EventsStatus.error,
        errorMessage: 'No se pudieron cargar los eventos: ${e.toString()}',
      ));
    }
  }

  /// Refresca la lista de eventos
  Future<void> _onRefreshRequested(
    EventsRefreshRequested event,
    Emitter<EventsState> emit,
  ) async {
    await _onLoadRequested(const EventsLoadRequested(), emit);
  }

  /// Carga los detalles de un evento específico
  Future<void> _onDetailLoadRequested(
    EventDetailLoadRequested event,
    Emitter<EventsState> emit,
  ) async {
    emit(state.copyWith(status: EventsStatus.loadingDetail));

    try {
      final respuesta = await _supabase
          .from('eventos')
          .select()
          .eq('id', event.eventId)
          .single();

      final selectedEvent = Event.fromJson(respuesta);
      emit(state.copyWith(
        status: EventsStatus.success,
        selectedEvent: selectedEvent,
        clearError: true,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: EventsStatus.error,
        errorMessage: 'Error al cargar evento: ${e.toString()}',
        clearSelectedEvent: true,
      ));
    }
  }

  /// Registra al usuario en un evento
  Future<void> _onRegisterRequested(
    EventRegisterRequested event,
    Emitter<EventsState> emit,
  ) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return;

    emit(state.copyWith(status: EventsStatus.processing));

    try {
      await _supabase.from('event_participants').insert({
        'event_id': event.eventId,
        'user_id': userId,
        'joined_at': DateTime.now().toIso8601String(),
      });

      // Recargar el evento para actualizar la lista de participantes
      add(EventDetailLoadRequested(event.eventId));
    } catch (e) {
      emit(state.copyWith(
        status: EventsStatus.error,
        errorMessage: 'Error al registrarse en el evento: ${e.toString()}',
      ));
    }
  }

  /// Cancela la inscripción del usuario en un evento
  Future<void> _onUnregisterRequested(
    EventUnregisterRequested event,
    Emitter<EventsState> emit,
  ) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return;

    emit(state.copyWith(status: EventsStatus.processing));

    try {
      await _supabase
          .from('event_participants')
          .delete()
          .eq('event_id', event.eventId)
          .eq('user_id', userId);

      // Recargar el evento para actualizar la lista de participantes
      add(EventDetailLoadRequested(event.eventId));
    } catch (e) {
      emit(state.copyWith(
        status: EventsStatus.error,
        errorMessage: 'Error al cancelar inscripción: ${e.toString()}',
      ));
    }
  }

  /// Limpia el evento seleccionado
  void _onSelectionCleared(
    EventSelectionCleared event,
    Emitter<EventsState> emit,
  ) {
    emit(state.copyWith(clearSelectedEvent: true));
  }

  /// Limpia el mensaje de error
  void _onErrorCleared(
    EventsErrorCleared event,
    Emitter<EventsState> emit,
  ) {
    emit(state.copyWith(clearError: true));
  }
}
