part of 'community_bloc.dart';

/// Clase auxiliar para combinar datos de la publicación con información adicional
class PublicacionConAutor extends Equatable {
  final Map<String, dynamic> publicacionData;
  final String? nombreAutor;
  final String? avatarUrl;
  final String? nombreRutaCompartida;
  final String? idRutaCompartida;
  final Map<String, dynamic>? eventoCompartidoData;
  final String? nombreOrganizadorEvento;

  const PublicacionConAutor({
    required this.publicacionData,
    this.nombreAutor,
    this.avatarUrl,
    this.nombreRutaCompartida,
    this.idRutaCompartida,
    this.eventoCompartidoData,
    this.nombreOrganizadorEvento,
  });

  @override
  List<Object?> get props => [
        publicacionData,
        nombreAutor,
        avatarUrl,
        nombreRutaCompartida,
        idRutaCompartida,
        eventoCompartidoData,
        nombreOrganizadorEvento,
      ];
}

/// Estados posibles de la pantalla de comunidad
enum CommunityStatus {
  /// Estado inicial
  initial,

  /// Cargando publicaciones
  loading,

  /// Publicaciones cargadas correctamente
  loaded,

  /// Publicando
  posting,

  /// Publicado exitosamente
  posted,

  /// Eliminado exitosamente
  deleted,

  /// Error
  error,
}

/// Estado del CommunityBloc
class CommunityState extends Equatable {
  const CommunityState({
    this.status = CommunityStatus.initial,
    this.publicaciones = const [],
    this.filteredPublicaciones = const [],
    this.selectedPost,
    this.filterQuery = '',
    this.typeFilter,
    this.errorMessage,
  });

  /// Estado actual
  final CommunityStatus status;

  /// Lista completa de publicaciones
  final List<PublicacionConAutor> publicaciones;

  /// Lista de publicaciones filtradas
  final List<PublicacionConAutor> filteredPublicaciones;

  /// Publicación seleccionada (para detalle)
  final PostModel? selectedPost;

  /// Query de filtro actual
  final String filterQuery;

  /// Filtro por tipo (null = todos)
  final String? typeFilter;

  /// Mensaje de error (si existe)
  final String? errorMessage;

  /// Publicaciones a mostrar
  List<PublicacionConAutor> get displayPublicaciones {
    if (filterQuery.isEmpty && typeFilter == null) {
      return publicaciones;
    }
    return filteredPublicaciones;
  }

  /// Crea una copia del estado con los campos modificados
  CommunityState copyWith({
    CommunityStatus? status,
    List<PublicacionConAutor>? publicaciones,
    List<PublicacionConAutor>? filteredPublicaciones,
    PostModel? selectedPost,
    String? filterQuery,
    String? typeFilter,
    String? errorMessage,
    bool clearError = false,
    bool clearSelectedPost = false,
    bool clearTypeFilter = false,
  }) {
    return CommunityState(
      status: status ?? this.status,
      publicaciones: publicaciones ?? this.publicaciones,
      filteredPublicaciones:
          filteredPublicaciones ?? this.filteredPublicaciones,
      selectedPost:
          clearSelectedPost ? null : (selectedPost ?? this.selectedPost),
      filterQuery: filterQuery ?? this.filterQuery,
      typeFilter: clearTypeFilter ? null : (typeFilter ?? this.typeFilter),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        status,
        publicaciones,
        filteredPublicaciones,
        selectedPost,
        filterQuery,
        typeFilter,
        errorMessage,
      ];
}
