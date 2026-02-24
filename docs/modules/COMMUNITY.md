# Módulo de Comunidad - MotoConnect

## Descripción

El módulo de comunidad permite a los usuarios compartir experiencias, publicar fotos, compartir rutas y eventos, e interactuar con otros motociclistas.

## Características

- Feed de publicaciones
- Crear posts de texto e imagen
- Compartir rutas
- Compartir eventos
- Compartir talleres
- Sistema de likes
- Comentarios en posts
- Perfil de autor

## Archivos del Módulo

### Pantallas

| Archivo | Descripción |
|---------|-------------|
| `presentation/views/community/community_screen.dart` | Feed de la comunidad |
| `presentation/views/community/create_post_screen.dart` | Crear publicación |
| `presentation/views/community/post_detail_screen.dart` | Detalle de post |

### BLoC

| Archivo | Descripción |
|---------|-------------|
| `presentation/blocs/community/community_bloc.dart` | Lógica de comunidad |
| `presentation/blocs/community/community_event.dart` | Eventos |
| `presentation/blocs/community/community_state.dart` | Estados |

### Casos de Uso

| Archivo | Descripción |
|---------|-------------|
| `domain/usecases/community/get_posts_usecase.dart` | Obtener posts |
| `domain/usecases/community/create_post_usecase.dart` | Crear post |
| `domain/usecases/community/like_post_usecase.dart` | Dar like |
| `domain/usecases/community/comment_post_usecase.dart` | Comentar |

### Repositorio y Servicio

| Archivo | Descripción |
|---------|-------------|
| `data/repositories/post_repository.dart` | Abstracción de posts |
| `data/services/api/post_api_service.dart` | Comunicación con Supabase |

### Modelo

| Archivo | Descripción |
|---------|-------------|
| `data/models/post_model.dart` | Modelo de publicación |

## Modelo de Datos

### PostModel

```dart
class PostModel {
  final String id;
  final String usuarioId;
  final String? nombreUsuario;
  final String? contenido;
  final String tipo;                    // texto, ruta_compartida, evento_compartido, taller_compartido
  final DateTime fecha;
  final String? imagenUrl;

  // Para posts de tipo ruta_compartida
  final String? referenciaRutaId;
  final String? nombreRutaCompartida;

  // Para posts de tipo evento_compartido
  final String? referenciaEventoId;
  final Map<String, dynamic>? eventoCompartidoData;
  final String? nombreOrganizadorEvento;

  // Para posts de tipo taller_compartido
  final String? referenciaTallerId;
}
```

### CommentModel

```dart
class CommentModel {
  final String id;
  final String postId;
  final String usuarioId;
  final String nombreUsuario;
  final String contenido;
  final DateTime fecha;
}
```

## Tipos de Publicaciones

| Tipo | Descripción | Campos Adicionales |
|------|-------------|-------------------|
| `texto` | Post de texto simple | `contenido`, `imagenUrl?` |
| `ruta_compartida` | Compartir una ruta | `referenciaRutaId`, `nombreRutaCompartida` |
| `evento_compartido` | Compartir un evento | `referenciaEventoId`, `eventoCompartidoData` |
| `taller_compartido` | Compartir un taller | `referenciaTallerId` |

## Estados del CommunityBloc

```dart
abstract class CommunityState {}

class CommunityInitial extends CommunityState {}

class CommunityLoading extends CommunityState {}

class CommunityLoaded extends CommunityState {
  final List<PostModel> posts;
  final Map<String, bool> likedPosts;    // postId -> hasLiked
  final Map<String, int> likeCounts;     // postId -> count
  final Map<String, int> commentCounts;  // postId -> count
}

class PostCreated extends CommunityState {
  final PostModel post;
}

class PostDetailLoaded extends CommunityState {
  final PostModel post;
  final List<CommentModel> comments;
  final bool hasLiked;
  final int likeCount;
}

class CommunityError extends CommunityState {
  final String message;
}
```

## Eventos del CommunityBloc

```dart
abstract class CommunityEvent {}

class LoadPosts extends CommunityEvent {}

class LoadMorePosts extends CommunityEvent {
  final int page;
}

class CreateTextPost extends CommunityEvent {
  final String contenido;
  final String? imagePath;
}

class ShareRoute extends CommunityEvent {
  final String rutaId;
  final String? mensaje;
}

class ShareEvent extends CommunityEvent {
  final String eventoId;
  final String? mensaje;
}

class ShareTaller extends CommunityEvent {
  final String tallerId;
  final String? mensaje;
}

class LikePost extends CommunityEvent {
  final String postId;
}

class UnlikePost extends CommunityEvent {
  final String postId;
}

class AddComment extends CommunityEvent {
  final String postId;
  final String contenido;
}

class DeleteComment extends CommunityEvent {
  final String commentId;
}

class DeletePost extends CommunityEvent {
  final String postId;
}

class LoadPostDetail extends CommunityEvent {
  final String postId;
}

class RefreshPosts extends CommunityEvent {}
```

## Flujos de Usuario

### 1. Ver Feed

```mermaid
sequenceDiagram
    participant User
    participant CommunityScreen
    participant CommunityBloc
    participant PostRepository
    participant Supabase

    User->>CommunityScreen: Abre comunidad
    CommunityScreen->>CommunityBloc: LoadPosts
    CommunityBloc->>PostRepository: getPosts()
    PostRepository->>Supabase: SELECT from comentarios_comunidad

    loop Para cada post
        PostRepository->>Supabase: GET nombre_usuario
        PostRepository->>Supabase: GET likes_count
    end

    Supabase-->>PostRepository: List<PostModel>
    PostRepository-->>CommunityBloc: posts
    CommunityBloc->>CommunityBloc: emit(CommunityLoaded)
    CommunityScreen-->>User: Mostrar feed
```

### 2. Crear Post con Imagen

```mermaid
sequenceDiagram
    participant User
    participant CreatePost
    participant CommunityBloc
    participant PostRepository
    participant Storage
    participant Supabase

    User->>CreatePost: Escribe contenido
    User->>CreatePost: Selecciona imagen
    User->>CreatePost: Presiona "Publicar"
    CreatePost->>CommunityBloc: CreateTextPost(contenido, imagePath)
    CommunityBloc->>PostRepository: uploadImage(imagePath)
    PostRepository->>Storage: upload(file)
    Storage-->>PostRepository: imageUrl
    PostRepository->>Supabase: INSERT comentarios_comunidad
    Supabase-->>PostRepository: PostModel
    PostRepository-->>CommunityBloc: post
    CommunityBloc->>CommunityBloc: emit(PostCreated)
    CreatePost-->>User: Navegar al feed
```

### 3. Dar Like

```mermaid
sequenceDiagram
    participant User
    participant PostCard
    participant CommunityBloc
    participant PostRepository
    participant Supabase

    User->>PostCard: Presiona corazón
    PostCard->>CommunityBloc: LikePost(postId)

    alt Ya tiene like
        CommunityBloc->>PostRepository: unlikePost(postId, userId)
        PostRepository->>Supabase: DELETE from likes
    else No tiene like
        CommunityBloc->>PostRepository: likePost(postId, userId)
        PostRepository->>Supabase: INSERT into likes
    end

    Supabase-->>PostRepository: Success
    CommunityBloc->>CommunityBloc: Actualizar likedPosts
    PostCard-->>User: Actualizar icono
```

## UI del Módulo

### Card de Post

```dart
Card(
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      // Header con autor
      ListTile(
        leading: CircleAvatar(
          backgroundImage: post.autorFotoUrl != null
            ? NetworkImage(post.autorFotoUrl!)
            : null,
          child: post.autorFotoUrl == null
            ? Icon(Icons.person)
            : null,
        ),
        title: Text(post.nombreUsuario ?? 'Usuario'),
        subtitle: Text(_formatDate(post.fecha)),
        trailing: PopupMenuButton(
          itemBuilder: (context) => [
            PopupMenuItem(value: 'report', child: Text('Reportar')),
            if (isOwner) PopupMenuItem(value: 'delete', child: Text('Eliminar')),
          ],
        ),
      ),

      // Contenido
      if (post.contenido != null)
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: Text(post.contenido!),
        ),

      // Imagen
      if (post.imagenUrl != null)
        Image.network(post.imagenUrl!, fit: BoxFit.cover),

      // Contenido embebido (ruta, evento, taller)
      if (post.tipo == 'ruta_compartida')
        SharedRouteCard(rutaId: post.referenciaRutaId!),
      if (post.tipo == 'evento_compartido')
        SharedEventCard(eventoData: post.eventoCompartidoData!),
      if (post.tipo == 'taller_compartido')
        SharedTallerCard(tallerId: post.referenciaTallerId!),

      // Acciones
      Padding(
        padding: EdgeInsets.all(8),
        child: Row(
          children: [
            // Like
            IconButton(
              icon: Icon(
                hasLiked ? Icons.favorite : Icons.favorite_border,
                color: hasLiked ? Colors.red : null,
              ),
              onPressed: () => bloc.add(
                hasLiked ? UnlikePost(post.id) : LikePost(post.id),
              ),
            ),
            Text('$likeCount'),

            SizedBox(width: 16),

            // Comentarios
            IconButton(
              icon: Icon(Icons.comment_outlined),
              onPressed: () => _openPostDetail(post.id),
            ),
            Text('$commentCount'),
          ],
        ),
      ),
    ],
  ),
)
```

### Pantalla de Crear Post

```dart
Scaffold(
  appBar: AppBar(
    title: Text('Nueva publicación'),
    actions: [
      TextButton(
        onPressed: _canPublish ? _publish : null,
        child: Text('Publicar'),
      ),
    ],
  ),
  body: Column(
    children: [
      // Campo de texto
      Expanded(
        child: TextField(
          controller: _contentController,
          maxLines: null,
          maxLength: 1000,
          decoration: InputDecoration(
            hintText: '¿Qué quieres compartir?',
            border: InputBorder.none,
            contentPadding: EdgeInsets.all(16),
          ),
        ),
      ),

      // Preview de imagen
      if (_selectedImage != null)
        Stack(
          children: [
            Image.file(_selectedImage!, height: 200, fit: BoxFit.cover),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton(
                icon: Icon(Icons.close),
                onPressed: () => setState(() => _selectedImage = null),
              ),
            ),
          ],
        ),

      // Barra de acciones
      Container(
        padding: EdgeInsets.all(8),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: Colors.grey.shade300)),
        ),
        child: Row(
          children: [
            IconButton(
              icon: Icon(Icons.photo),
              onPressed: _pickImage,
            ),
            IconButton(
              icon: Icon(Icons.route),
              onPressed: _shareRoute,
            ),
            IconButton(
              icon: Icon(Icons.event),
              onPressed: _shareEvent,
            ),
          ],
        ),
      ),
    ],
  ),
)
```

### Detalle de Post con Comentarios

```dart
Scaffold(
  body: Column(
    children: [
      // Post completo
      Expanded(
        child: SingleChildScrollView(
          child: Column(
            children: [
              PostCard(post: post, showFullContent: true),
              Divider(),

              // Lista de comentarios
              ListView.builder(
                shrinkWrap: true,
                physics: NeverScrollableScrollPhysics(),
                itemCount: comments.length,
                itemBuilder: (context, index) {
                  final comment = comments[index];
                  return ListTile(
                    leading: CircleAvatar(child: Text(comment.nombreUsuario[0])),
                    title: Text(comment.nombreUsuario),
                    subtitle: Text(comment.contenido),
                    trailing: Text(_formatDate(comment.fecha)),
                  );
                },
              ),
            ],
          ),
        ),
      ),

      // Campo de comentario
      Container(
        padding: EdgeInsets.all(8),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _commentController,
                decoration: InputDecoration(
                  hintText: 'Escribe un comentario...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
              ),
            ),
            IconButton(
              icon: Icon(Icons.send),
              onPressed: _sendComment,
            ),
          ],
        ),
      ),
    ],
  ),
)
```

## Tablas de Base de Datos

```sql
-- Tabla de publicaciones
CREATE TABLE comentarios_comunidad (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    usuario_id UUID NOT NULL REFERENCES usuarios(id) ON DELETE CASCADE,
    tipo TEXT NOT NULL DEFAULT 'texto',
    contenido TEXT,
    imagen_url TEXT,
    referencia_ruta_id UUID REFERENCES rutas_realizadas(id),
    referencia_evento_id UUID REFERENCES eventos(id),
    referencia_taller_id UUID,
    fecha TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Tabla de likes
CREATE TABLE likes (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    post_id UUID NOT NULL REFERENCES comentarios_comunidad(id) ON DELETE CASCADE,
    usuario_id UUID NOT NULL REFERENCES usuarios(id) ON DELETE CASCADE,
    fecha TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(post_id, usuario_id)
);

-- Tabla de comentarios
CREATE TABLE comentarios (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    post_id UUID NOT NULL REFERENCES comentarios_comunidad(id) ON DELETE CASCADE,
    usuario_id UUID NOT NULL REFERENCES usuarios(id) ON DELETE CASCADE,
    contenido TEXT NOT NULL,
    fecha TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

## Métodos del PostApiService

| Método | Descripción |
|--------|-------------|
| `getPosts(limit)` | Obtener publicaciones |
| `getPostsPaginated(page, limit)` | Paginado |
| `getPostById(postId)` | Post específico |
| `createPost(userId, contenido, imagenUrl?)` | Crear post |
| `createTextPost(userId, contenido)` | Post de texto |
| `shareRoute(userId, rutaId, mensaje?)` | Compartir ruta |
| `shareEvent(userId, eventoId, mensaje?)` | Compartir evento |
| `shareTaller(userId, tallerId, mensaje?)` | Compartir taller |
| `updatePost(postId, contenido?)` | Actualizar |
| `deletePost(postId)` | Eliminar |
| `getUserPosts(userId)` | Posts de usuario |
| `uploadImage(imagePath)` | Subir imagen |
| `likePost(postId, userId)` | Dar like |
| `unlikePost(postId, userId)` | Quitar like |
| `hasUserLikedPost(postId, userId)` | Verificar like |
| `getPostLikesCount(postId)` | Contar likes |
| `addComment(postId, userId, content)` | Agregar comentario |
| `getPostComments(postId)` | Comentarios |
| `deleteComment(commentId, userId)` | Eliminar comentario |
| `getPostCommentsCount(postId)` | Contar comentarios |

## Constantes

```dart
// lib/core/constants/api_constants.dart

static const int maxPostContentLength = 1000;
static const int maxCommentLength = 500;
static const int postsPerPage = 10;
static const int commentsPerPage = 20;

// Tipos de publicaciones
static const String postTypeText = 'texto';
static const String postTypeSharedRoute = 'ruta_compartida';
static const String postTypeSharedEvent = 'evento_compartido';
static const String postTypeSharedTaller = 'taller_compartido';

// Bucket de Storage
static const String postsBucket = 'posts';
```

## Rutas de Navegación

| Ruta | Pantalla |
|------|----------|
| `/comunidad` | CommunityScreen |

---

*Ver también: [ROUTES.md](./ROUTES.md) para compartir rutas*
