import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../data/models/post_model.dart';
import '../../../core/config/supabase_config.dart';

part 'community_event.dart';
part 'community_state.dart';

/// CommunityBloc - Gestiona el estado de la pantalla de Comunidad
///
/// Este BLoC reemplaza a CommunityViewModel.
/// Es responsable de:
/// - Cargar publicaciones de la comunidad
/// - Crear nuevas publicaciones
/// - Manejar likes, comentarios
/// - Cachear nombres de usuarios
class CommunityBloc extends Bloc<CommunityEvent, CommunityState> {
  CommunityBloc() : super(const CommunityState()) {
    on<CommunityLoadRequested>(_onLoadRequested);
    on<CommunityRefreshRequested>(_onRefreshRequested);
    on<CommunityTextPostRequested>(_onTextPostRequested);
    on<CommunityPostCreateRequested>(_onPostCreateRequested);
    on<CommunityPostDetailLoadRequested>(_onPostDetailLoadRequested);
    on<CommunityPostLikeToggled>(_onPostLikeToggled);
    on<CommunityPostSaveToggled>(_onPostSaveToggled);
    on<CommunityCommentAdded>(_onCommentAdded);
    on<CommunityPostDeleteRequested>(_onPostDeleteRequested);
    on<CommunityFilterChanged>(_onFilterChanged);
    on<CommunityTypeFilterChanged>(_onTypeFilterChanged);
    on<CommunityErrorCleared>(_onErrorCleared);
    on<CommunityMediaPostRequested>(_onMediaPostRequested);
    on<CommunityPostEditRequested>(_onPostEditRequested);
  }

  // Getter para evaluación perezosa de Supabase
  SupabaseClient get _supabase => SupabaseConfig.client;

  // Cache de datos de usuarios (nombre y avatar)
  final Map<String, Map<String, String?>> _cacheUsuarios = {};

  /// Carga las publicaciones de la comunidad
  Future<void> _onLoadRequested(
    CommunityLoadRequested event,
    Emitter<CommunityState> emit,
  ) async {
    emit(state.copyWith(status: CommunityStatus.loading));

    try {
      final respuestaPublicaciones = await _supabase
          .from('comentarios_comunidad')
          .select()
          .order('fecha', ascending: false);

      List<PublicacionConAutor> tempLista = [];

      // Limpiar cache para datos actualizados
      _cacheUsuarios.clear();

      for (var publicacionData in respuestaPublicaciones) {
        // Obtener datos del autor
        String? nombreAutor;
        String? avatarAutor;
        final autorId = publicacionData['usuario_id'] as String?;
        if (autorId != null) {
          final datosAutor = await _obtenerDatosUsuario(autorId);
          nombreAutor = datosAutor['nombre'];
          avatarAutor = datosAutor['foto_perfil_url'];
        }

        // Variables para rutas y eventos compartidos
        String? nombreRutaComp;
        String? idRutaComp = publicacionData['referencia_ruta_id'] as String?;
        Map<String, dynamic>? eventoDataComp;
        String? nombreOrganizadorEv;
        String? idEventoComp =
            publicacionData['referencia_evento_id'] as String?;

        final tipoPublicacion = publicacionData['tipo'] as String?;

        // Si es una ruta compartida, obtener su nombre
        if (tipoPublicacion == 'ruta_compartida' && idRutaComp != null) {
          try {
            final rutaRes = await _supabase
                .from('rutas_realizadas')
                .select('nombre_ruta')
                .eq('id', idRutaComp)
                .single();
            nombreRutaComp = rutaRes['nombre_ruta'] as String?;
          } catch (e) {
            debugPrint('Error obteniendo nombre de ruta compartida: $e');
            nombreRutaComp = "Ruta eliminada o no encontrada";
          }
        }
        // Si es un evento compartido, obtener sus datos
        else if (tipoPublicacion == 'evento_compartido' &&
            idEventoComp != null) {
          try {
            final eventoRes = await _supabase
                .from('eventos')
                .select()
                .eq('id', idEventoComp)
                .single();
            eventoDataComp = eventoRes;

            final organizadorIdEvento = eventoDataComp['creado_por'] as String?;
            if (organizadorIdEvento != null) {
              final datosOrganizador = await _obtenerDatosUsuario(organizadorIdEvento);
              nombreOrganizadorEv = datosOrganizador['nombre'];
            }
          } catch (e) {
            debugPrint('Error obteniendo datos del evento compartido: $e');
            eventoDataComp = {
              'titulo': 'Evento no disponible',
              'descripcion': 'Este evento pudo haber sido eliminado.',
              'id': idEventoComp,
            };
            nombreOrganizadorEv = "Desconocido";
          }
        }

        tempLista.add(
          PublicacionConAutor(
            publicacionData: publicacionData,
            nombreAutor: nombreAutor ?? "Usuario Anónimo",
            avatarUrl: avatarAutor,
            nombreRutaCompartida: nombreRutaComp,
            idRutaCompartida: idRutaComp,
            eventoCompartidoData: eventoDataComp,
            nombreOrganizadorEvento: nombreOrganizadorEv,
          ),
        );
      }

      emit(state.copyWith(
        status: CommunityStatus.loaded,
        publicaciones: tempLista,
        filteredPublicaciones:
            _filterPublicaciones(tempLista, state.filterQuery, state.typeFilter),
        clearError: true,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: CommunityStatus.error,
        errorMessage: 'Error al cargar publicaciones: ${e.toString()}',
      ));
      debugPrint('Error en CommunityBloc._onLoadRequested: $e');
    }
  }

  /// Refresca las publicaciones
  Future<void> _onRefreshRequested(
    CommunityRefreshRequested event,
    Emitter<CommunityState> emit,
  ) async {
    await _onLoadRequested(const CommunityLoadRequested(), emit);
  }

  /// Crea una publicación de texto simple
  Future<void> _onTextPostRequested(
    CommunityTextPostRequested event,
    Emitter<CommunityState> emit,
  ) async {
    final currentUser = _supabase.auth.currentUser;

    if (currentUser == null) {
      emit(state.copyWith(errorMessage: 'Debes iniciar sesión para publicar'));
      return;
    }

    if (event.content.trim().isEmpty) {
      emit(state.copyWith(errorMessage: 'Escribe algo para publicar'));
      return;
    }

    emit(state.copyWith(status: CommunityStatus.posting));

    try {
      await _supabase.from('comentarios_comunidad').insert({
        'usuario_id': currentUser.id,
        'contenido': event.content.trim(),
        'tipo': 'texto',
        'fecha': DateTime.now().toIso8601String(),
      });

      emit(state.copyWith(status: CommunityStatus.posted));

      // Recargar publicaciones
      add(const CommunityLoadRequested());
    } catch (e) {
      emit(state.copyWith(
        status: CommunityStatus.error,
        errorMessage: 'Error al crear la publicación: ${e.toString()}',
      ));
      debugPrint('Error en CommunityBloc._onTextPostRequested: $e');
    }
  }

  /// Crea una publicación con todos los campos
  Future<void> _onPostCreateRequested(
    CommunityPostCreateRequested event,
    Emitter<CommunityState> emit,
  ) async {
    final currentUser = _supabase.auth.currentUser;

    if (currentUser == null) {
      emit(state.copyWith(errorMessage: 'Debes iniciar sesión para publicar'));
      return;
    }

    emit(state.copyWith(status: CommunityStatus.posting));

    try {
      await _supabase.from('comentarios_comunidad').insert({
        'usuario_id': currentUser.id,
        'contenido': event.postData['content'],
        'tipo': 'texto',
        'categoria': event.postData['category'],
        'titulo': event.postData['title'],
        'es_anonimo': event.postData['is_anonymous'] ?? false,
        'fecha': DateTime.now().toIso8601String(),
      });

      emit(state.copyWith(status: CommunityStatus.posted));

      // Recargar publicaciones
      add(const CommunityLoadRequested());
    } catch (e) {
      emit(state.copyWith(
        status: CommunityStatus.error,
        errorMessage: 'Error al crear publicación: ${e.toString()}',
      ));
      debugPrint('Error en CommunityBloc._onPostCreateRequested: $e');
    }
  }

  /// Carga el detalle de una publicación
  Future<void> _onPostDetailLoadRequested(
    CommunityPostDetailLoadRequested event,
    Emitter<CommunityState> emit,
  ) async {
    emit(state.copyWith(status: CommunityStatus.loading));

    try {
      final publicacionData = await _supabase
          .from('comentarios_comunidad')
          .select()
          .eq('id', event.postId)
          .single();

      String? nombreAutor;
      final autorId = publicacionData['usuario_id'] as String?;
      if (autorId != null) {
        final datosAutor = await _obtenerDatosUsuario(autorId);
        nombreAutor = datosAutor['nombre'];
      }

      final selectedPost = PostModel.fromJson({
        'id': publicacionData['id'],
        'usuario_id': publicacionData['usuario_id'],
        'nombre_usuario': nombreAutor,
        'contenido': publicacionData['contenido'],
        'tipo': publicacionData['tipo'] ?? 'texto',
        'fecha': publicacionData['fecha'],
        'categoria': publicacionData['categoria'],
        'titulo': publicacionData['titulo'],
        'likes_count': 0,
        'comments_count': 0,
        'is_liked': false,
        'is_saved': false,
      });

      emit(state.copyWith(
        status: CommunityStatus.loaded,
        selectedPost: selectedPost,
        clearError: true,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: CommunityStatus.error,
        errorMessage: 'Error al cargar publicación: ${e.toString()}',
      ));
      debugPrint('Error en CommunityBloc._onPostDetailLoadRequested: $e');
    }
  }

  /// Toggle like en publicación
  Future<void> _onPostLikeToggled(
    CommunityPostLikeToggled event,
    Emitter<CommunityState> emit,
  ) async {
    final currentUser = _supabase.auth.currentUser;
    if (currentUser == null) return;

    try {
      if (state.selectedPost != null) {
        final newLikesCount = state.selectedPost!.isLiked
            ? state.selectedPost!.likesCount - 1
            : state.selectedPost!.likesCount + 1;

        final updatedPost = state.selectedPost!.copyWith(
          isLiked: !state.selectedPost!.isLiked,
          likesCount: newLikesCount,
        );

        emit(state.copyWith(selectedPost: updatedPost));
      }
    } catch (e) {
      debugPrint('Error al dar like: $e');
    }
  }

  /// Toggle guardar publicación
  Future<void> _onPostSaveToggled(
    CommunityPostSaveToggled event,
    Emitter<CommunityState> emit,
  ) async {
    final currentUser = _supabase.auth.currentUser;
    if (currentUser == null) return;

    try {
      if (state.selectedPost != null) {
        final updatedPost = state.selectedPost!.copyWith(
          isSaved: !state.selectedPost!.isSaved,
        );

        emit(state.copyWith(selectedPost: updatedPost));
      }
    } catch (e) {
      debugPrint('Error al guardar publicación: $e');
    }
  }

  /// Agregar comentario a publicación
  Future<void> _onCommentAdded(
    CommunityCommentAdded event,
    Emitter<CommunityState> emit,
  ) async {
    final currentUser = _supabase.auth.currentUser;

    if (currentUser == null) {
      emit(state.copyWith(errorMessage: 'Debes iniciar sesión para comentar'));
      return;
    }

    try {
      await _supabase.from('comentarios_posts').insert({
        'post_id': event.postId,
        'usuario_id': currentUser.id,
        'contenido': event.comment,
        'fecha': DateTime.now().toIso8601String(),
      });

      // Recargar el detalle del post
      add(CommunityPostDetailLoadRequested(event.postId));
    } catch (e) {
      emit(state.copyWith(
        errorMessage: 'Error al agregar comentario: ${e.toString()}',
      ));
      debugPrint('Error en CommunityBloc._onCommentAdded: $e');
    }
  }

  /// Elimina una publicación
  Future<void> _onPostDeleteRequested(
    CommunityPostDeleteRequested event,
    Emitter<CommunityState> emit,
  ) async {
    final currentUser = _supabase.auth.currentUser;

    if (currentUser == null) {
      emit(state.copyWith(errorMessage: 'Debes iniciar sesión'));
      return;
    }

    emit(state.copyWith(status: CommunityStatus.loading));

    try {
      await _supabase
          .from('comentarios_comunidad')
          .delete()
          .eq('id', event.postId)
          .eq('usuario_id', currentUser.id);

      // Remover de la lista local
      final updatedPublicaciones = state.publicaciones
          .where((p) => p.publicacionData['id'] != event.postId)
          .toList();

      emit(state.copyWith(
        status: CommunityStatus.deleted,
        publicaciones: updatedPublicaciones,
        filteredPublicaciones: _filterPublicaciones(
          updatedPublicaciones,
          state.filterQuery,
          state.typeFilter,
        ),
        clearError: true,
      ));

      await Future.delayed(const Duration(milliseconds: 300));
      emit(state.copyWith(status: CommunityStatus.loaded));
    } catch (e) {
      emit(state.copyWith(
        status: CommunityStatus.error,
        errorMessage: 'Error al eliminar publicación: ${e.toString()}',
      ));
      debugPrint('Error en CommunityBloc._onPostDeleteRequested: $e');
    }
  }

  /// Filtra las publicaciones por query
  void _onFilterChanged(
    CommunityFilterChanged event,
    Emitter<CommunityState> emit,
  ) {
    emit(state.copyWith(
      filterQuery: event.query,
      filteredPublicaciones:
          _filterPublicaciones(state.publicaciones, event.query, state.typeFilter),
    ));
  }

  /// Filtra las publicaciones por tipo
  void _onTypeFilterChanged(
    CommunityTypeFilterChanged event,
    Emitter<CommunityState> emit,
  ) {
    emit(state.copyWith(
      typeFilter: event.type,
      clearTypeFilter: event.type == null,
      filteredPublicaciones:
          _filterPublicaciones(state.publicaciones, state.filterQuery, event.type),
    ));
  }

  /// Limpia el mensaje de error
  void _onErrorCleared(
    CommunityErrorCleared event,
    Emitter<CommunityState> emit,
  ) {
    emit(state.copyWith(clearError: true));
  }

  /// Crea una publicación con media (imagen o video)
  Future<void> _onMediaPostRequested(
    CommunityMediaPostRequested event,
    Emitter<CommunityState> emit,
  ) async {
    final currentUser = _supabase.auth.currentUser;

    if (currentUser == null) {
      emit(state.copyWith(errorMessage: 'Debes iniciar sesión para publicar'));
      return;
    }

    emit(state.copyWith(status: CommunityStatus.posting));

    try {
      await _supabase.from('comentarios_comunidad').insert({
        'usuario_id': currentUser.id,
        'contenido': event.content?.trim().isEmpty == true ? null : event.content?.trim(),
        'tipo': event.tipo,
        'media_url': event.mediaUrl,
        'fecha': DateTime.now().toIso8601String(),
      });

      emit(state.copyWith(status: CommunityStatus.posted));

      // Recargar publicaciones
      add(const CommunityLoadRequested());
    } catch (e) {
      emit(state.copyWith(
        status: CommunityStatus.error,
        errorMessage: 'Error al crear la publicación: ${e.toString()}',
      ));
      debugPrint('Error en CommunityBloc._onMediaPostRequested: $e');
    }
  }

  /// Edita una publicación existente
  Future<void> _onPostEditRequested(
    CommunityPostEditRequested event,
    Emitter<CommunityState> emit,
  ) async {
    final currentUser = _supabase.auth.currentUser;

    if (currentUser == null) {
      emit(state.copyWith(errorMessage: 'Debes iniciar sesión'));
      return;
    }

    emit(state.copyWith(status: CommunityStatus.loading));

    try {
      await _supabase
          .from('comentarios_comunidad')
          .update({'contenido': event.newContent})
          .eq('id', event.postId)
          .eq('usuario_id', currentUser.id);

      emit(state.copyWith(status: CommunityStatus.posted));

      // Recargar publicaciones
      add(const CommunityLoadRequested());
    } catch (e) {
      emit(state.copyWith(
        status: CommunityStatus.error,
        errorMessage: 'Error al editar publicación: ${e.toString()}',
      ));
      debugPrint('Error en CommunityBloc._onPostEditRequested: $e');
    }
  }

  /// Filtra publicaciones por contenido y/o tipo
  List<PublicacionConAutor> _filterPublicaciones(
    List<PublicacionConAutor> publicaciones,
    String query,
    String? typeFilter,
  ) {
    var filtered = publicaciones;

    // Filtrar por tipo
    if (typeFilter != null) {
      filtered = filtered
          .where((p) => p.publicacionData['tipo'] == typeFilter)
          .toList();
    }

    // Filtrar por query
    if (query.trim().isNotEmpty) {
      final queryLower = query.toLowerCase();
      filtered = filtered.where((pubConAutor) {
        final contenido =
            (pubConAutor.publicacionData['contenido'] as String?)
                    ?.toLowerCase() ??
                '';
        final nombreAutor = pubConAutor.nombreAutor?.toLowerCase() ?? '';
        return contenido.contains(queryLower) ||
            nombreAutor.contains(queryLower);
      }).toList();
    }

    return filtered;
  }

  /// Obtiene los datos de un usuario por su ID (con cache)
  Future<Map<String, String?>> _obtenerDatosUsuario(String userId) async {
    if (_cacheUsuarios.containsKey(userId)) {
      return _cacheUsuarios[userId]!;
    }

    try {
      final respuesta = await _supabase
          .from('usuarios')
          .select('nombre, foto_perfil_url')
          .eq('id', userId)
          .single();

      final nombre = respuesta['nombre'] as String?;
      final fotoPerfilUrl = respuesta['foto_perfil_url'] as String?;

      final datos = {'nombre': nombre, 'foto_perfil_url': fotoPerfilUrl};
      _cacheUsuarios[userId] = datos;
      return datos;
    } catch (e) {
      debugPrint('Error obteniendo datos para usuario $userId: $e');
      return {'nombre': 'Usuario Anónimo', 'foto_perfil_url': null};
    }
  }

  /// Obtiene el ID del usuario actual
  String? get currentUserId => _supabase.auth.currentUser?.id;
}
