import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../data/models/navigation_session.dart';
import '../../../../data/models/navigation_step.dart';
import '../../../../domain/usecases/navigation/start_navigation_usecase.dart';
import '../../../../domain/usecases/navigation/update_navigation_progress_usecase.dart';
import '../../../../domain/usecases/navigation/pause_navigation_usecase.dart';
import '../../../../domain/usecases/navigation/resume_navigation_usecase.dart';
import '../../../../domain/usecases/navigation/end_navigation_usecase.dart';
import '../../../../domain/usecases/navigation/recalculate_route_usecase.dart';
import '../../../../services/location_tracking_service.dart';
import '../../../../services/navigation_voice_service.dart';

part 'navigation_event.dart';
part 'navigation_state.dart';

/// NavigationBloc - Gestiona el estado de navegación Turn-by-Turn
///
/// Este BLoC reemplaza a NavigationViewModel.
/// Es responsable de:
/// - Iniciar/pausar/reanudar/finalizar navegación
/// - Actualizar progreso en tiempo real
/// - Detectar desvíos y recalcular rutas
/// - Manejar anuncios de voz
class NavigationBloc extends Bloc<NavigationEvent, NavigationState> {
  NavigationBloc({
    required StartNavigationUseCase startNavigationUseCase,
    required UpdateNavigationProgressUseCase updateProgressUseCase,
    required PauseNavigationUseCase pauseNavigationUseCase,
    required ResumeNavigationUseCase resumeNavigationUseCase,
    required EndNavigationUseCase endNavigationUseCase,
    required RecalculateRouteUseCase recalculateRouteUseCase,
    required LocationTrackingService locationService,
    required NavigationVoiceService voiceService,
  })  : _startNavigationUseCase = startNavigationUseCase,
        _updateProgressUseCase = updateProgressUseCase,
        _pauseNavigationUseCase = pauseNavigationUseCase,
        _resumeNavigationUseCase = resumeNavigationUseCase,
        _endNavigationUseCase = endNavigationUseCase,
        _recalculateRouteUseCase = recalculateRouteUseCase,
        _locationService = locationService,
        _voiceService = voiceService,
        super(const NavigationState()) {
    on<NavigationStartRequested>(_onStartRequested);
    on<NavigationPauseRequested>(_onPauseRequested);
    on<NavigationResumeRequested>(_onResumeRequested);
    on<NavigationEndRequested>(_onEndRequested);
    on<NavigationRecalculateRequested>(_onRecalculateRequested);
    on<NavigationSaveRouteRequested>(_onSaveRouteRequested);
    on<NavigationErrorCleared>(_onErrorCleared);
    on<_NavigationLocationUpdated>(_onLocationUpdated);
    on<_NavigationProgressAnnouncement>(_onProgressAnnouncement);
  }

  // ========================================
  // DEPENDENCIAS
  // ========================================

  final StartNavigationUseCase _startNavigationUseCase;
  final UpdateNavigationProgressUseCase _updateProgressUseCase;
  final PauseNavigationUseCase _pauseNavigationUseCase;
  final ResumeNavigationUseCase _resumeNavigationUseCase;
  final EndNavigationUseCase _endNavigationUseCase;
  final RecalculateRouteUseCase _recalculateRouteUseCase;
  final LocationTrackingService _locationService;
  final NavigationVoiceService _voiceService;

  /// Stream subscription de ubicación
  StreamSubscription<Position>? _locationSubscription;

  /// Timer para anuncios periódicos de progreso
  Timer? _progressAnnouncementTimer;

  // ========================================
  // HANDLERS
  // ========================================

  /// Inicia la navegación
  Future<void> _onStartRequested(
    NavigationStartRequested event,
    Emitter<NavigationState> emit,
  ) async {
    try {
      emit(state.copyWith(
        status: NavigationStatus.planning,
        isCalculating: true,
        clearError: true,
      ));

      // Ejecutar UseCase
      final session = await _startNavigationUseCase.execute(
        destination: event.destination,
        destinationName: event.destinationName,
        sesionGrupalId: event.sesionGrupalId,
        mode: event.mode,
      );

      emit(state.copyWith(
        status: NavigationStatus.navigating,
        currentSession: session,
        isCalculating: false,
      ));

      // Inicializar voz
      await _voiceService.initialize();

      // Anunciar primera instrucción
      if (session.currentStep != null) {
        await _voiceService.announceInstruction(
          session.currentStep!.instruction,
          session.currentStep!.distanceText,
          stepIndex: session.currentStepIndex,
        );
      }

      // Iniciar tracking de ubicación
      await _startLocationTracking();

      // Iniciar anuncios periódicos cada 2 minutos
      _progressAnnouncementTimer = Timer.periodic(
        const Duration(minutes: 2),
        (timer) {
          add(const _NavigationProgressAnnouncement());
        },
      );
    } catch (e) {
      emit(state.copyWith(
        status: NavigationStatus.cancelled,
        isCalculating: false,
        errorMessage: 'Error al iniciar navegación: ${e.toString()}',
      ));
      debugPrint('Error en NavigationBloc._onStartRequested: $e');
    }
  }

  /// Pausa la navegación
  Future<void> _onPauseRequested(
    NavigationPauseRequested event,
    Emitter<NavigationState> emit,
  ) async {
    if (state.currentSession == null || !state.isNavigating) return;

    try {
      await _pauseNavigationUseCase.execute(state.currentSession!.id);
      emit(state.copyWith(status: NavigationStatus.paused));
    } catch (e) {
      emit(state.copyWith(
        errorMessage: 'Error al pausar: ${e.toString()}',
      ));
      debugPrint('Error en NavigationBloc._onPauseRequested: $e');
    }
  }

  /// Reanuda la navegación
  Future<void> _onResumeRequested(
    NavigationResumeRequested event,
    Emitter<NavigationState> emit,
  ) async {
    if (state.currentSession == null || !state.isPaused) return;

    try {
      await _resumeNavigationUseCase.execute(state.currentSession!.id);
      emit(state.copyWith(status: NavigationStatus.navigating));
    } catch (e) {
      emit(state.copyWith(
        errorMessage: 'Error al reanudar: ${e.toString()}',
      ));
      debugPrint('Error en NavigationBloc._onResumeRequested: $e');
    }
  }

  /// Finaliza la navegación
  Future<void> _onEndRequested(
    NavigationEndRequested event,
    Emitter<NavigationState> emit,
  ) async {
    if (state.currentSession == null) return;

    try {
      await _endNavigationUseCase.execute(
        sessionId: state.currentSession!.id,
        completed: event.completed,
      );

      final newStatus = event.completed
          ? NavigationStatus.completed
          : NavigationStatus.cancelled;

      // Cancelar suscripciones
      await _locationSubscription?.cancel();
      _locationSubscription = null;
      _progressAnnouncementTimer?.cancel();
      _progressAnnouncementTimer = null;

      emit(state.copyWith(status: newStatus));
    } catch (e) {
      emit(state.copyWith(
        errorMessage: 'Error al finalizar: ${e.toString()}',
      ));
      debugPrint('Error en NavigationBloc._onEndRequested: $e');
    }
  }

  /// Recalcula la ruta
  Future<void> _onRecalculateRequested(
    NavigationRecalculateRequested event,
    Emitter<NavigationState> emit,
  ) async {
    if (state.currentSession == null) return;

    try {
      emit(state.copyWith(isCalculating: true));

      final updatedSession = await _recalculateRouteUseCase.execute(
        currentSession: state.currentSession!,
      );

      emit(state.copyWith(
        status: NavigationStatus.navigating,
        currentSession: updatedSession,
        isCalculating: false,
      ));
    } catch (e) {
      emit(state.copyWith(
        isCalculating: false,
        errorMessage: 'Error al recalcular: ${e.toString()}',
      ));
      debugPrint('Error en NavigationBloc._onRecalculateRequested: $e');
    }
  }

  /// Guarda la ruta completada en Supabase
  Future<void> _onSaveRouteRequested(
    NavigationSaveRouteRequested event,
    Emitter<NavigationState> emit,
  ) async {
    if (state.currentSession == null || !state.isCompleted) {
      emit(state.copyWith(
        errorMessage: 'No hay sesión completada para guardar',
      ));
      return;
    }

    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid == null) {
      emit(state.copyWith(
        errorMessage: 'Usuario no autenticado',
      ));
      return;
    }

    try {
      // Convertir polyline a JSON
      final puntosJson = state.currentSession!.completePolyline
          .map((p) => {'lat': p.latitude, 'lng': p.longitude})
          .toList();

      // Calcular métricas reales
      final distanciaKm = state.currentSession!.totalDistanceMeters / 1000.0;
      final duracionMinutos = state.currentSession!.elapsedTime.inMinutes;

      // Guardar en Supabase
      await Supabase.instance.client.from('rutas_realizadas').insert({
        'usuario_id': uid,
        'nombre_ruta': event.routeName,
        'fecha': DateTime.now().toIso8601String(),
        'puntos': puntosJson,
        'distancia_km': distanciaKm,
        'duracion_minutos': duracionMinutos,
        'imagen_url': null,
        'descripcion_ruta':
            event.routeDescription?.isEmpty == true ? null : event.routeDescription,
      });

      emit(state.copyWith(routeSaved: true));

      debugPrint(
          'Ruta guardada: ${event.routeName} ($distanciaKm km, $duracionMinutos min)');
    } catch (e) {
      emit(state.copyWith(
        errorMessage: 'Error al guardar ruta: ${e.toString()}',
      ));
      debugPrint('Error en NavigationBloc._onSaveRouteRequested: $e');
    }
  }

  /// Limpia el mensaje de error
  void _onErrorCleared(
    NavigationErrorCleared event,
    Emitter<NavigationState> emit,
  ) {
    emit(state.copyWith(clearError: true));
  }

  /// Callback cuando cambia la ubicación
  Future<void> _onLocationUpdated(
    _NavigationLocationUpdated event,
    Emitter<NavigationState> emit,
  ) async {
    if (state.currentSession == null || !state.isNavigating) return;

    try {
      final currentLocation = LatLng(
        event.position.latitude,
        event.position.longitude,
      );
      final currentSpeedKmh = event.position.speed * 3.6; // m/s a km/h

      // Guardar índice de paso anterior para detectar cambios
      final previousStepIndex = state.currentSession!.currentStepIndex;

      // Actualizar progreso
      final updatedSession = await _updateProgressUseCase.execute(
        currentSession: state.currentSession!,
        currentLocation: currentLocation,
        currentSpeedKmh: currentSpeedKmh,
      );

      emit(state.copyWith(
        currentSession: updatedSession,
        lastKnownLocation: currentLocation,
      ));

      // Detectar cambio de paso y anunciar nueva instrucción
      if (updatedSession.currentStepIndex != previousStepIndex) {
        if (updatedSession.currentStep != null) {
          await _voiceService.announceInstruction(
            updatedSession.currentStep!.instruction,
            updatedSession.currentStep!.distanceText,
            stepIndex: updatedSession.currentStepIndex,
          );
        }
      }

      // Alertas de proximidad a giros
      if (updatedSession.currentStep != null) {
        final distanceToStep = updatedSession.currentStep!.distanceMeters;

        // Alerta a 200m
        if (distanceToStep <= 200 && distanceToStep > 150) {
          await _voiceService.announceProximityAlert(
            updatedSession.currentStep!.instruction,
            200,
          );
        }
        // Alerta a 100m
        else if (distanceToStep <= 100 && distanceToStep > 50) {
          await _voiceService.announceProximityAlert(
            updatedSession.currentStep!.instruction,
            100,
          );
        }
      }

      // Verificar si llegó al destino
      if (updatedSession.isLastStep) {
        final distanceToEnd = Geolocator.distanceBetween(
          currentLocation.latitude,
          currentLocation.longitude,
          updatedSession.destination.latitude,
          updatedSession.destination.longitude,
        );

        // Si está a menos de 30 metros del destino, marcar como completado
        if (distanceToEnd < 30.0) {
          // Anunciar llegada
          await _voiceService.announceArrival();

          // Cancelar suscripciones
          await _locationSubscription?.cancel();
          _locationSubscription = null;
          _progressAnnouncementTimer?.cancel();
          _progressAnnouncementTimer = null;

          emit(state.copyWith(status: NavigationStatus.completed));
        }
      }
    } catch (e) {
      debugPrint('Error actualizando progreso: $e');
    }
  }

  /// Anuncio periódico de progreso
  Future<void> _onProgressAnnouncement(
    _NavigationProgressAnnouncement event,
    Emitter<NavigationState> emit,
  ) async {
    if (state.currentSession != null && state.isNavigating) {
      await _voiceService.announceProgress(
        state.currentSession!.remainingDistanceText,
        state.currentSession!.remainingDurationText,
      );
    }
  }

  // ========================================
  // MÉTODOS PRIVADOS
  // ========================================

  /// Inicia el tracking de ubicación
  Future<void> _startLocationTracking() async {
    // Cancelar suscripción previa si existe
    await _locationSubscription?.cancel();

    // Suscribirse al stream de ubicación
    _locationSubscription = _locationService.ubicacionStream.listen(
      (position) {
        add(_NavigationLocationUpdated(position));
      },
      onError: (error) {
        debugPrint('Error en ubicación: $error');
        add(NavigationErrorCleared()); // Limpiar para emitir nuevo error
        // El error se manejará en el siguiente evento
      },
    );
  }

  // ========================================
  // LIFECYCLE
  // ========================================

  @override
  Future<void> close() {
    _locationSubscription?.cancel();
    _progressAnnouncementTimer?.cancel();
    _voiceService.dispose();
    return super.close();
  }
}
