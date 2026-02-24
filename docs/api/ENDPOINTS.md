# Documentación de Endpoints y Servicios API

Este documento describe todos los servicios API de MotoConnect y sus métodos disponibles.

## Arquitectura de Servicios

```
BLoC/UseCase → Repository → API Service → Supabase Client
```

Los servicios API son la capa más baja de abstracción que interactúa directamente con Supabase.

---

## 1. AuthApiService

**Archivo**: `lib/data/services/api/auth_api_service.dart`

Gestiona autenticación y sesión de usuarios.

### Métodos

| Método | Parámetros | Retorno | Descripción |
|--------|------------|---------|-------------|
| `getCurrentUser()` | - | `Future<UserModel?>` | Obtiene usuario actual |
| `signIn()` | `email`, `password` | `Future<UserModel>` | Inicia sesión |
| `signUp()` | `email`, `password`, `nombre` | `Future<UserModel>` | Registra usuario |
| `signOut()` | - | `Future<void>` | Cierra sesión |
| `resetPassword()` | `email` | `Future<void>` | Envía email de recuperación |
| `signInWithGoogle()` | - | `Future<UserModel>` | Login con Google |

### Ejemplo de Uso

```dart
final authService = AuthApiService();

// Login
try {
  final user = await authService.signIn(
    email: 'usuario@ejemplo.com',
    password: 'contraseña123',
  );
  print('Bienvenido ${user.nombre}');
} on AuthException catch (e) {
  print('Error: ${e.message}');
}

// Registro
final newUser = await authService.signUp(
  email: 'nuevo@ejemplo.com',
  password: 'contraseña123',
  nombre: 'Juan Pérez',
);

// Login con Google
final googleUser = await authService.signInWithGoogle();
```

### Excepciones

- `AuthException` - Error de autenticación con mensaje descriptivo

---

## 2. UserApiService

**Archivo**: `lib/data/services/api/user_api_service.dart`

Gestiona perfiles de usuario.

### Métodos

| Método | Parámetros | Retorno | Descripción |
|--------|------------|---------|-------------|
| `getUserProfile()` | `userId` | `Future<UserModel?>` | Obtiene perfil por ID |
| `getCurrentUserProfile()` | - | `Future<UserModel?>` | Perfil del usuario actual |
| `updateUserProfile()` | `userId`, `nombre?`, `modeloMoto?`, `fotoPerfil?` | `Future<void>` | Actualiza perfil |
| `upsertUserProfile()` | `userId`, `email`, `nombre`, ... | `Future<void>` | Crea o actualiza perfil |
| `deleteUserProfile()` | `userId` | `Future<void>` | Elimina perfil |
| `getUserProfiles()` | `userIds[]` | `Future<List<UserModel>>` | Obtiene múltiples perfiles |
| `searchUsersByName()` | `query` | `Future<List<UserModel>>` | Busca usuarios por nombre |
| `getAllUsers()` | - | `Future<List<UserModel>>` | Lista todos los usuarios |

### Ejemplo de Uso

```dart
final userService = UserApiService();

// Obtener perfil actual
final profile = await userService.getCurrentUserProfile();

// Actualizar perfil
await userService.updateUserProfile(
  userId: 'uuid-del-usuario',
  nombre: 'Nuevo Nombre',
  modeloMoto: 'Yamaha MT-07',
);

// Buscar usuarios
final results = await userService.searchUsersByName('Juan');
```

---

## 3. RouteApiService

**Archivo**: `lib/data/services/api/route_api_service.dart`

Gestiona rutas de motocicleta.

### Métodos

| Método | Parámetros | Retorno | Descripción |
|--------|------------|---------|-------------|
| `getRoutes()` | - | `Future<List<RouteModel>>` | Obtiene todas las rutas |
| `getRouteById()` | `routeId` | `Future<RouteModel?>` | Obtiene ruta por ID |
| `getUserRoutes()` | `userId` | `Future<List<RouteModel>>` | Rutas de un usuario |
| `createRoute()` | datos de ruta | `Future<RouteModel>` | Crea nueva ruta |
| `updateRoute()` | `routeId`, datos | `Future<void>` | Actualiza ruta |
| `deleteRoute()` | `routeId` | `Future<void>` | Elimina ruta |
| `toggleFavorite()` | `routeId` | `Future<void>` | Marca/desmarca favorita |
| `getFavoriteRoutes()` | `userId` | `Future<List<RouteModel>>` | Rutas favoritas |

### Ejemplo de Uso

```dart
final routeService = RouteApiService();

// Guardar ruta
final route = await routeService.createRoute(
  userId: currentUser.id,
  nombre: 'Ruta al volcán',
  origenLat: 19.4326,
  origenLng: -99.1332,
  destinoLat: 19.0234,
  destinoLng: -98.6289,
  distanciaKm: 125.5,
  duracionMinutos: 180,
  polyline: 'encodedPolylineString...',
);

// Obtener rutas del usuario
final myRoutes = await routeService.getUserRoutes(currentUser.id);
```

---

## 4. EventApiService

**Archivo**: `lib/data/services/api/event_api_service.dart`

Gestiona eventos de motociclismo.

### Métodos CRUD

| Método | Parámetros | Retorno | Descripción |
|--------|------------|---------|-------------|
| `getEvents()` | - | `Future<List<Event>>` | Todos los eventos |
| `getEventById()` | `eventId` | `Future<Event?>` | Evento por ID |
| `createEvent()` | datos del evento | `Future<Event>` | Crea evento |
| `updateEvent()` | `eventId`, datos | `Future<void>` | Actualiza evento |
| `deleteEvent()` | `eventId` | `Future<void>` | Elimina evento |

### Métodos de Participantes

| Método | Parámetros | Retorno | Descripción |
|--------|------------|---------|-------------|
| `joinEvent()` | `eventId`, `userId`, `estado?` | `Future<void>` | Unirse a evento |
| `updateAttendanceStatus()` | `eventId`, `userId`, `estado` | `Future<void>` | Actualizar estado |
| `leaveEvent()` | `eventId`, `userId` | `Future<void>` | Abandonar evento |
| `getEventParticipants()` | `eventId` | `Future<List<String>>` | IDs de participantes |
| `getEventParticipantsDetailed()` | `eventId` | `Future<List<EventParticipantModel>>` | Participantes con detalles |
| `isUserJoined()` | `eventId`, `userId` | `Future<bool>` | Verificar participación |
| `getEventParticipantsCount()` | `eventId` | `Future<int>` | Contar participantes |

### Métodos de Búsqueda y Filtrado

| Método | Parámetros | Retorno | Descripción |
|--------|------------|---------|-------------|
| `searchEvents()` | `query` | `Future<List<Event>>` | Buscar eventos |
| `getUpcomingEvents()` | - | `Future<List<Event>>` | Eventos futuros |
| `getPastEvents()` | - | `Future<List<Event>>` | Eventos pasados |
| `getEventsByUser()` | `userId` | `Future<List<Event>>` | Eventos creados por usuario |
| `getEventsUserJoined()` | `userId` | `Future<List<Event>>` | Eventos donde participa |
| `getEventsByLocation()` | `location` | `Future<List<Event>>` | Por ubicación |
| `getEventsByDateRange()` | `startDate`, `endDate` | `Future<List<Event>>` | Por rango de fechas |

### Ejemplo de Uso

```dart
final eventService = EventApiService();

// Crear evento
final event = await eventService.createEvent(
  title: 'Rodada al Nevado',
  description: 'Ruta panorámica de 4 horas',
  date: DateTime(2026, 3, 15, 8, 0),
  puntoEncuentro: 'Plaza del motociclista',
  createdBy: currentUser.id,
  puntoEncuentroLat: 19.4326,
  puntoEncuentroLng: -99.1332,
);

// Unirse a evento
await eventService.joinEvent(event.id, currentUser.id);

// Obtener eventos próximos
final upcoming = await eventService.getUpcomingEvents();
```

---

## 5. PostApiService

**Archivo**: `lib/data/services/api/post_api_service.dart`

Gestiona publicaciones de la comunidad.

### Métodos de Publicaciones

| Método | Parámetros | Retorno | Descripción |
|--------|------------|---------|-------------|
| `getPosts()` | `limit?` | `Future<List<PostModel>>` | Obtener publicaciones |
| `getPostsPaginated()` | `page`, `limit?` | `Future<List<PostModel>>` | Paginado |
| `getPostById()` | `postId` | `Future<PostModel?>` | Post por ID |
| `createPost()` | `userId`, `contenido`, `imagenUrl?` | `Future<PostModel>` | Crear post |
| `createTextPost()` | `userId`, `contenido` | `Future<PostModel>` | Post de texto |
| `shareRoute()` | `userId`, `rutaId`, `mensaje?` | `Future<PostModel>` | Compartir ruta |
| `shareEvent()` | `userId`, `eventoId`, `mensaje?` | `Future<PostModel>` | Compartir evento |
| `shareTaller()` | `userId`, `tallerId`, `mensaje?` | `Future<PostModel>` | Compartir taller |
| `updatePost()` | `postId`, `contenido?` | `Future<void>` | Actualizar post |
| `deletePost()` | `postId` | `Future<void>` | Eliminar post |
| `getUserPosts()` | `userId` | `Future<List<PostModel>>` | Posts de usuario |
| `uploadImage()` | `imagePath` | `Future<String>` | Subir imagen |

### Métodos de Likes

| Método | Parámetros | Retorno | Descripción |
|--------|------------|---------|-------------|
| `likePost()` | `postId`, `userId` | `Future<void>` | Dar like |
| `unlikePost()` | `postId`, `userId` | `Future<void>` | Quitar like |
| `hasUserLikedPost()` | `postId`, `userId` | `Future<bool>` | Verificar like |
| `getPostLikesCount()` | `postId` | `Future<int>` | Contar likes |

### Métodos de Comentarios

| Método | Parámetros | Retorno | Descripción |
|--------|------------|---------|-------------|
| `addComment()` | `postId`, `userId`, `content` | `Future<CommentModel>` | Agregar comentario |
| `getPostComments()` | `postId` | `Future<List<CommentModel>>` | Comentarios de post |
| `getPostCommentsPaginated()` | `postId`, `page`, `limit?` | `Future<List<CommentModel>>` | Comentarios paginados |
| `deleteComment()` | `commentId`, `userId` | `Future<void>` | Eliminar comentario |
| `updateComment()` | `commentId`, `userId`, `content` | `Future<CommentModel>` | Editar comentario |
| `getPostCommentsCount()` | `postId` | `Future<int>` | Contar comentarios |

### Ejemplo de Uso

```dart
final postService = PostApiService();

// Crear publicación con imagen
final imageUrl = await postService.uploadImage('/path/to/image.jpg');
final post = await postService.createPost(
  userId: currentUser.id,
  contenido: '¡Gran rodada de hoy!',
  imagenUrl: imageUrl,
);

// Compartir una ruta
await postService.shareRoute(
  userId: currentUser.id,
  rutaId: 'uuid-de-la-ruta',
  mensaje: 'Recomiendo esta ruta panorámica',
);

// Dar like
await postService.likePost(postId: post.id, userId: currentUser.id);

// Comentar
await postService.addComment(
  postId: post.id,
  userId: currentUser.id,
  content: '¡Excelente foto!',
);
```

---

## 6. TallerApiService

**Archivo**: `lib/data/services/api/taller_api_service.dart`

Gestiona talleres mecánicos.

### Métodos

| Método | Parámetros | Retorno | Descripción |
|--------|------------|---------|-------------|
| `getTalleres()` | - | `Future<List<TallerModel>>` | Todos los talleres |
| `getTallerById()` | `tallerId` | `Future<TallerModel?>` | Taller por ID |
| `searchTalleres()` | `query` | `Future<List<TallerModel>>` | Buscar talleres |
| `getTalleresCercanos()` | `lat`, `lng`, `radio?` | `Future<List<TallerModel>>` | Talleres cercanos |
| `rateTaller()` | `tallerId`, `userId`, `rating`, `comentario?` | `Future<void>` | Calificar taller |
| `getTallerReviews()` | `tallerId` | `Future<List<ReviewModel>>` | Reseñas de taller |

### Ejemplo de Uso

```dart
final tallerService = TallerApiService();

// Obtener talleres cercanos
final talleres = await tallerService.getTalleresCercanos(
  lat: 19.4326,
  lng: -99.1332,
  radio: 5000, // 5km
);

// Calificar taller
await tallerService.rateTaller(
  tallerId: 'uuid-del-taller',
  userId: currentUser.id,
  rating: 5,
  comentario: 'Excelente servicio, muy recomendado',
);
```

---

## 7. GoogleDirectionsService

**Archivo**: `lib/data/services/navigation/google_directions_service.dart`

Integración con Google Directions API para navegación.

### Métodos

| Método | Parámetros | Retorno | Descripción |
|--------|------------|---------|-------------|
| `getDirections()` | `origin`, `destination`, opciones | `Future<DirectionsResponse>` | Obtener direcciones |
| `recalculateRoute()` | `currentLocation`, `destination`, `mode?` | `Future<DirectionsResponse>` | Recalcular ruta |
| `extractNavigationSteps()` | `response` | `List<NavigationStep>` | Extraer pasos de nav |
| `extractCompletePolyline()` | `response` | `List<LatLng>` | Extraer polyline completa |
| `decodePolyline()` | `encoded` | `List<LatLng>` | Decodificar polyline |
| `encodePolyline()` | `points` | `String` | Codificar polyline |
| `getTotalDistance()` | `response` | `double` | Distancia total en metros |
| `getTotalDuration()` | `response` | `int` | Duración total en segundos |
| `getBounds()` | `response` | `LatLngBounds?` | Bounds para cámara |

### Parámetros de getDirections

| Parámetro | Tipo | Default | Descripción |
|-----------|------|---------|-------------|
| `origin` | `LatLng` | requerido | Punto de origen |
| `destination` | `LatLng` | requerido | Punto de destino |
| `waypoints` | `List<LatLng>?` | null | Puntos intermedios |
| `mode` | `String` | 'driving' | Modo de transporte |
| `alternatives` | `bool` | false | Rutas alternativas |
| `avoidTolls` | `bool` | false | Evitar peajes |
| `avoidHighways` | `bool` | false | Evitar autopistas |
| `avoidFerries` | `bool` | false | Evitar ferries |

### Ejemplo de Uso

```dart
final directionsService = GoogleDirectionsService(
  apiKey: ApiConstants.googleMapsApiKey,
);

// Obtener direcciones
final response = await directionsService.getDirections(
  origin: LatLng(19.4326, -99.1332),
  destination: LatLng(19.0234, -98.6289),
  mode: 'driving',
  avoidTolls: true,
);

if (response.isSuccess) {
  // Extraer pasos de navegación
  final steps = directionsService.extractNavigationSteps(response);

  // Obtener polyline para dibujar en mapa
  final polyline = directionsService.extractCompletePolyline(response);

  // Información de la ruta
  final distance = directionsService.getTotalDistance(response);
  final duration = directionsService.getTotalDuration(response);

  print('Distancia: ${distance / 1000} km');
  print('Duración: ${duration ~/ 60} minutos');
}
```

---

## 8. NavigationTrackingService

**Archivo**: `lib/data/services/navigation/navigation_tracking_service.dart`

Servicio de tracking para navegación activa.

### Métodos

| Método | Parámetros | Retorno | Descripción |
|--------|------------|---------|-------------|
| `startTracking()` | `callback` | `Future<void>` | Iniciar tracking GPS |
| `stopTracking()` | - | `Future<void>` | Detener tracking |
| `getCurrentLocation()` | - | `Future<Position>` | Ubicación actual |
| `calculateDistance()` | `point1`, `point2` | `double` | Distancia entre puntos |
| `isOnRoute()` | `currentPos`, `routePoints`, `tolerance?` | `bool` | Verificar si está en ruta |

---

## Servicios Locales

### CacheService

**Archivo**: `lib/data/services/local/cache_service.dart`

Caché en memoria para datos frecuentes.

### StorageService

**Archivo**: `lib/data/services/local/storage_service.dart`

Almacenamiento persistente con SharedPreferences.

---

## Manejo de Errores

Todos los servicios manejan errores de forma consistente:

```dart
try {
  final result = await someService.someMethod();
} catch (e) {
  // Los servicios lanzan Exception con mensaje descriptivo
  print('Error: ${e.toString()}');
}
```

### Excepciones Personalizadas

- `AuthException` - Errores de autenticación
- `Exception` - Errores generales de API

### Mensajes de Error en Español

El `AuthApiService` mapea errores comunes a español:

| Error Original | Mensaje en Español |
|----------------|-------------------|
| Invalid login credentials | Correo o contraseña incorrectos |
| Email not confirmed | Por favor confirma tu correo electrónico |
| User already registered | Este correo ya está registrado |
| Password... | La contraseña debe tener al menos 6 caracteres |

---

## Configuración de Cliente

Todos los servicios utilizan el cliente Supabase singleton:

```dart
final SupabaseClient _supabase = SupabaseConfig.client;
```

Esto asegura una única instancia del cliente en toda la aplicación.

---

*Para esquema de base de datos, ver [SUPABASE_SCHEMA.md](./SUPABASE_SCHEMA.md)*
