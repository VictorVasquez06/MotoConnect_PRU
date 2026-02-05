part of 'navigation_bloc.dart';

/// Estado del NavigationBloc
class NavigationState extends Equatable {
  const NavigationState({
    this.status = NavigationStatus.planning,
    this.currentSession,
    this.lastKnownLocation,
    this.isCalculating = false,
    this.routeSaved = false,
    this.errorMessage,
  });

  /// Estado actual de la navegación
  final NavigationStatus status;

  /// Sesión de navegación actual
  final NavigationSession? currentSession;

  /// Última ubicación conocida
  final LatLng? lastKnownLocation;

  /// Indica si está calculando ruta
  final bool isCalculating;

  /// Indica si la ruta fue guardada
  final bool routeSaved;

  /// Mensaje de error (si existe)
  final String? errorMessage;

  // ========================================
  // GETTERS DE CONVENIENCIA
  // ========================================

  /// Paso actual de navegación
  NavigationStep? get currentStep => currentSession?.currentStep;

  /// Siguiente paso
  NavigationStep? get nextStep => currentSession?.nextStep;

  /// Indica si está navegando
  bool get isNavigating => status == NavigationStatus.navigating;

  /// Indica si está pausado
  bool get isPaused => status == NavigationStatus.paused;

  /// Indica si está fuera de ruta
  bool get isOffRoute => status == NavigationStatus.offRoute;

  /// Indica si está completado
  bool get isCompleted => status == NavigationStatus.completed;

  /// Indica si fue cancelado
  bool get isCancelled => status == NavigationStatus.cancelled;

  /// Indica si hay sesión activa
  bool get hasActiveSession => currentSession != null;

  /// ETA formateado
  String? get etaFormatted {
    if (currentSession == null) return null;
    final eta = currentSession!.estimatedArrivalTime;
    return '${eta.hour.toString().padLeft(2, '0')}:${eta.minute.toString().padLeft(2, '0')}';
  }

  /// Crea una copia del estado con los campos modificados
  NavigationState copyWith({
    NavigationStatus? status,
    NavigationSession? currentSession,
    LatLng? lastKnownLocation,
    bool? isCalculating,
    bool? routeSaved,
    String? errorMessage,
    bool clearError = false,
    bool clearSession = false,
  }) {
    return NavigationState(
      status: status ?? this.status,
      currentSession:
          clearSession ? null : (currentSession ?? this.currentSession),
      lastKnownLocation: lastKnownLocation ?? this.lastKnownLocation,
      isCalculating: isCalculating ?? this.isCalculating,
      routeSaved: routeSaved ?? this.routeSaved,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        status,
        currentSession,
        lastKnownLocation,
        isCalculating,
        routeSaved,
        errorMessage,
      ];
}
