part of 'community_bloc.dart';

/// Eventos del CommunityBloc
///
/// Define las acciones que pueden ocurrir en la pantalla de Comunidad.
sealed class CommunityEvent extends Equatable {
  const CommunityEvent();

  @override
  List<Object?> get props => [];
}

/// Cargar publicaciones
class CommunityLoadRequested extends CommunityEvent {
  const CommunityLoadRequested();
}

/// Refrescar publicaciones
class CommunityRefreshRequested extends CommunityEvent {
  const CommunityRefreshRequested();
}

/// Crear publicación de texto simple
class CommunityTextPostRequested extends CommunityEvent {
  const CommunityTextPostRequested(this.content);

  final String content;

  @override
  List<Object?> get props => [content];
}

/// Crear publicación con todos los campos
class CommunityPostCreateRequested extends CommunityEvent {
  const CommunityPostCreateRequested(this.postData);

  final Map<String, dynamic> postData;

  @override
  List<Object?> get props => [postData];
}

/// Cargar detalle de una publicación
class CommunityPostDetailLoadRequested extends CommunityEvent {
  const CommunityPostDetailLoadRequested(this.postId);

  final String postId;

  @override
  List<Object?> get props => [postId];
}

/// Toggle like en publicación
class CommunityPostLikeToggled extends CommunityEvent {
  const CommunityPostLikeToggled(this.postId);

  final String postId;

  @override
  List<Object?> get props => [postId];
}

/// Toggle guardar publicación
class CommunityPostSaveToggled extends CommunityEvent {
  const CommunityPostSaveToggled(this.postId);

  final String postId;

  @override
  List<Object?> get props => [postId];
}

/// Agregar comentario a publicación
class CommunityCommentAdded extends CommunityEvent {
  const CommunityCommentAdded({
    required this.postId,
    required this.comment,
  });

  final String postId;
  final String comment;

  @override
  List<Object?> get props => [postId, comment];
}

/// Eliminar publicación
class CommunityPostDeleteRequested extends CommunityEvent {
  const CommunityPostDeleteRequested(this.postId);

  final String postId;

  @override
  List<Object?> get props => [postId];
}

/// Filtrar publicaciones
class CommunityFilterChanged extends CommunityEvent {
  const CommunityFilterChanged(this.query);

  final String query;

  @override
  List<Object?> get props => [query];
}

/// Filtrar por tipo de publicación
class CommunityTypeFilterChanged extends CommunityEvent {
  const CommunityTypeFilterChanged(this.type);

  final String? type; // null = todos

  @override
  List<Object?> get props => [type];
}

/// Limpiar mensaje de error
class CommunityErrorCleared extends CommunityEvent {
  const CommunityErrorCleared();
}

/// Crear publicación con media (imagen o video)
class CommunityMediaPostRequested extends CommunityEvent {
  const CommunityMediaPostRequested({
    this.content,
    required this.mediaUrl,
    required this.tipo,
  });

  final String? content;
  final String mediaUrl;
  final String tipo; // 'imagen' o 'video'

  @override
  List<Object?> get props => [content, mediaUrl, tipo];
}

/// Editar publicación
class CommunityPostEditRequested extends CommunityEvent {
  const CommunityPostEditRequested({
    required this.postId,
    required this.newContent,
  });

  final String postId;
  final String newContent;

  @override
  List<Object?> get props => [postId, newContent];
}
