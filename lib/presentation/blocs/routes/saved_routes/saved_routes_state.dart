part of 'saved_routes_bloc.dart';

/// Estados posibles de la pantalla de Rutas Guardadas
enum SavedRoutesStatus {
  /// Estado inicial
  initial,

  /// Cargando rutas
  loading,

  /// Rutas cargadas correctamente
  loaded,

  /// Error al cargar
  error,

  /// Procesando acción (eliminar, compartir)
  processing,

  /// Ruta compartida exitosamente
  shared,

  /// Ruta eliminada exitosamente
  deleted,

  /// Ruta guardada/creada exitosamente
  saved,
}

/// Estado del SavedRoutesBloc
///
/// Representa el estado de la pantalla de Rutas Guardadas.
class SavedRoutesState extends Equatable {
  const SavedRoutesState({
    this.status = SavedRoutesStatus.initial,
    this.routes = const [],
    this.filteredRoutes = const [],
    this.selectedRoute,
    this.filterQuery = '',
    this.errorMessage,
  });

  /// Estado actual
  final SavedRoutesStatus status;

  /// Lista completa de rutas
  final List<Map<String, dynamic>> routes;

  /// Lista de rutas filtradas
  final List<Map<String, dynamic>> filteredRoutes;

  /// Ruta seleccionada (para detalle)
  final Map<String, dynamic>? selectedRoute;

  /// Query de filtro actual
  final String filterQuery;

  /// Mensaje de error (si existe)
  final String? errorMessage;

  /// Rutas a mostrar (filtradas si hay query, todas si no)
  List<Map<String, dynamic>> get displayRoutes =>
      filterQuery.isEmpty ? routes : filteredRoutes;

  /// Crea una copia del estado con los campos modificados
  SavedRoutesState copyWith({
    SavedRoutesStatus? status,
    List<Map<String, dynamic>>? routes,
    List<Map<String, dynamic>>? filteredRoutes,
    Map<String, dynamic>? selectedRoute,
    String? filterQuery,
    String? errorMessage,
    bool clearError = false,
    bool clearSelectedRoute = false,
  }) {
    return SavedRoutesState(
      status: status ?? this.status,
      routes: routes ?? this.routes,
      filteredRoutes: filteredRoutes ?? this.filteredRoutes,
      selectedRoute:
          clearSelectedRoute ? null : (selectedRoute ?? this.selectedRoute),
      filterQuery: filterQuery ?? this.filterQuery,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        status,
        routes,
        filteredRoutes,
        selectedRoute,
        filterQuery,
        errorMessage,
      ];
}
