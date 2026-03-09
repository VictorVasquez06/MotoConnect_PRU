# Módulo de Comunidad

## Descripción

Feed social donde los motociclistas comparten experiencias, fotos, videos y referencias a rutas, eventos y talleres. Los posts se almacenan en la tabla `comentarios_comunidad` (nombre histórico).

---

## Archivos

| Archivo | Rol |
|---------|-----|
| `lib/presentation/views/community/community_screen.dart` | Feed principal con lista de posts |
| `lib/presentation/views/community/create_post_screen.dart` | Crear nuevo post |
| `lib/presentation/views/community/post_detail_screen.dart` | Detalle de un post |
| `lib/presentation/blocs/community/community_bloc.dart` | Estado del módulo |
| `lib/data/models/post_model.dart` | Modelo de post |
| `lib/data/repositories/post_repository.dart` | Repositorio |
| `lib/data/services/api/post_api_service.dart` | Servicio Supabase |
| `lib/domain/usecases/community/get_posts_usecase.dart` | Obtener feed |
| `lib/domain/usecases/community/create_post_usecase.dart` | Crear publicación |

---

## Modelo `PostModel`

```dart
class PostModel {
  final String id;
  final String usuarioId;
  final String? contenido;
  final String? titulo;
  final String tipo;           // 'texto' | 'imagen' | 'video' | 'ruta_compartida' | 'evento_compartido' | 'taller_compartido'
  final String? mediaUrl;      // URL de imagen o video en Storage (bucket 'posts')
  final String? imagenUrl;     // Campo histórico (alias de mediaUrl en algunos contextos)
  final String? categoria;
  final String? referenciaRutaId;
  final String? referenciaEventoId;
  final String? referenciaTallerId;
  final int likesCount;
  final int comentariosCount;
  final DateTime fecha;
  // Datos del autor (del JOIN con usuarios)
  final String? autorNombre;
  final String? autorFotoUrl;
}
```

---

## Tabla `comentarios_comunidad`

> El nombre histórico de la tabla es `comentarios_comunidad`, pero en la app funciona como el **feed de posts**. La constante en código es `ApiConstants.postsTable = 'comentarios_comunidad'`.

Tipos de post (`tipo`):
| Tipo | Descripción |
|------|-------------|
| `texto` | Solo texto |
| `imagen` | Texto + imagen en Storage |
| `video` | Texto + video en Storage |
| `ruta_compartida` | Referencia a una ruta (`referencia_ruta_id`) |
| `evento_compartido` | Referencia a un evento (`referencia_evento_id`) |
| `taller_compartido` | Referencia a un taller (`referencia_taller_id`) |

---

## Storage de Media

Los archivos de posts (imágenes y videos) se suben al bucket `posts` de Supabase Storage.

- El campo `media_url` almacena la URL pública del archivo
- `imagen_url` es un campo histórico que puede contener también URLs de imágenes
- Los videos se reproducen con `video_player ^2.9.2`

---

## Casos de Uso

### `GetPostsUseCase`
- `execute({limit, offset})` — feed paginado con datos del autor
- Paginación: `ApiConstants.postsPerPage = 10`

### `CreatePostUseCase`
- Valida que haya contenido o media
- Sube imagen/video a Storage si aplica
- Inserta en `comentarios_comunidad`

---

## Estado del BLoC (`CommunityBloc`)

```dart
enum CommunityStatus { initial, loading, loaded, error }

class CommunityState {
  final CommunityStatus status;
  final List<PostModel> posts;
  final bool hasMore;         // para paginación infinita
  final String? errorMessage;
}

// Eventos principales
class CommunityPostsLoadRequested extends CommunityEvent {}
class CommunityPostsRefreshRequested extends CommunityEvent {}
class CommunityPostCreateRequested extends CommunityEvent { final PostModel post; }
class CommunityPostUpdateRequested extends CommunityEvent { final String postId; final String contenido; }
class CommunityPostDeleteRequested extends CommunityEvent { final String postId; }
```

---

## Edición de Posts

La edición de posts usa un `StatefulWidget` (`_EditarPublicacionDialog`) que es dueño del `TextEditingController` para evitar el error de assertion `_dependents.isEmpty` que ocurre cuando el controller se dispone externamente mientras el diálogo aún cierra con animación.

---

## Likes y Comentarios

Los contadores `likes_count` y `comentarios_count` existen en la BD pero la funcionalidad completa de likes y comentarios está **pendiente de implementación**. No hay tablas separadas de likes/comentarios activas actualmente — el conteo se incrementa/decrementa manualmente cuando la funcionalidad sea implementada.
