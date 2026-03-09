# Servicios API — MotoConnect

Todos los servicios se comunican con Supabase usando el SDK `supabase_flutter`. No hay endpoints REST propios — todo va directo a Supabase PostgREST.

---

## AuthApiService
**Tabla:** `auth` (Supabase Auth)

| Método | Descripción |
|--------|-------------|
| `signIn(email, password)` | Login con email/password |
| `signUp(email, password, nombre)` | Registro → trigger crea fila en `usuarios` |
| `signInWithGoogle()` | OAuth Google |
| `signOut()` | Cierra sesión |
| `getCurrentUser()` | Usuario autenticado actual |
| `getCurrentSession()` | Sesión activa con token |

---

## UserApiService
**Tabla:** `usuarios`

| Método | Descripción |
|--------|-------------|
| `getUserById(id)` | Perfil por ID |
| `updateUser(id, data)` | Actualiza nombre, apodo, moto, etc. |
| `updateProfilePhoto(id, url)` | Actualiza `foto_perfil_url` |
| `updateMapColor(id, color)` | Actualiza `color_mapa` |
| `searchUsers(query)` | Búsqueda por nombre/apodo |

---

## EventApiService
**Tablas:** `eventos`, `evento_grupos`, `participantes_eventos`

| Método | Descripción |
|--------|-------------|
| `getUpcomingEvents()` | Eventos próximos (futuros, activos) |
| `getEventById(id)` | Detalle con join a `evento_grupos(grupo_id, grupos_ruta(nombre))` |
| `createEvent(data)` | Crea evento + filas en `evento_grupos` |
| `updateEvent(id, data)` | Actualiza evento + sincroniza `evento_grupos` |
| `deleteEvent(id)` | Elimina evento |
| `joinEvent(eventId, userId)` | Inscribirse (`estado = confirmado`) |
| `leaveEvent(eventId, userId)` | Abandonar evento |
| `getEventParticipants(eventId)` | Lista de participantes con join a `usuarios` |
| `isUserParticipant(eventId, userId)` | Verificar inscripción |

---

## RouteApiService
**Tablas:** `rutas_realizadas`, `sesiones_ruta_activa`, `sesiones_navegacion`, `progreso_navegacion_tiempo_real`

| Método | Descripción |
|--------|-------------|
| `getRoutes()` | Todas las rutas (públicas) |
| `getRoutesByUser(userId)` | Rutas del usuario |
| `getRouteById(id)` | Detalle de ruta |
| `createRoute(data)` | Guardar ruta nueva |
| `updateRoute(id, data)` | Editar ruta |
| `deleteRoute(id)` | Eliminar ruta |
| `getSavedRoutesForUser(userId)` | Rutas guardadas/favoritas |
| `getRoutesCreatedByUser(userId)` | Rutas creadas por el usuario |
| `isRouteSavedByUser(routeId, userId)` | Verificar si está guardada |
| `createNavigationSession(data)` | Crear sesión de navegación |
| `updateNavigationSession(id, data)` | Actualizar estado/paso |
| `updateNavigationProgress(data)` | UPSERT en progreso tiempo real |

---

## PostApiService
**Tabla:** `comentarios_comunidad`

> **Nota:** La tabla se llama `comentarios_comunidad` por razones históricas pero almacena los **posts** del feed social.

| Método | Descripción |
|--------|-------------|
| `getPosts({limit, offset})` | Feed paginado con join a `usuarios` |
| `getPostById(id)` | Post con datos del autor |
| `createPost(data)` | Nuevo post (texto, imagen, video, referencia) |
| `updatePost(id, data)` | Editar contenido |
| `deletePost(id)` | Eliminar post |

---

## TallerApiService
**Tabla:** `talleres`

| Método | Descripción |
|--------|-------------|
| `getTalleres()` | Todos los talleres |
| `getTallerById(id)` | Detalle de taller |
| `createTaller(data)` | Registrar nuevo taller |
| `updateTaller(id, data)` | Editar taller |
| `deleteTaller(id)` | Eliminar taller |
| `getTalleresNearby(lat, lng, radiusKm)` | Búsqueda geoespacial via `buscar_talleres_cercanos()` |
| `searchTalleres(query)` | Búsqueda por nombre |
| `getTalleresByUser(userId)` | Talleres creados por el usuario |

---

## NotificationApiService
**Tabla:** `fcm_tokens`

| Método | Descripción |
|--------|-------------|
| `saveToken(userId, token, platform)` | UPSERT del token FCM del dispositivo |
| `deleteToken(token)` | Eliminar token al cerrar sesión |

---

## GrupoRepository (directo a Supabase)

El módulo de grupos accede directamente a Supabase desde el repositorio (sin servicio API separado).

**Tablas:** `grupos_ruta`, `miembros_grupo`, `solicitudes_grupo`, `usuarios_bloqueados_grupo`, `sesiones_ruta_activa`, `participantes_sesion`, `rutas_sesion`, `ubicaciones_tiempo_real`

Operaciones principales:
- CRUD de grupos y membresías
- Flujo de solicitudes (crear, aprobar, rechazar, bloquear)
- Crear/unirse/finalizar sesiones activas
- Streams en tiempo real de ubicaciones y rutas de sesión
