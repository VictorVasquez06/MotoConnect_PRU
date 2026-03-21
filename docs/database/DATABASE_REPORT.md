# MotoConnect — Database Report

**Project ID**: otxzwutudsruildrtuzy
**Region**: us-east-2 (AWS)
**Report Date**: 2026-03-21
**Applied Migrations**: 23
**Tables**: 18
**Views**: 4
**Triggers**: 20 (17 in public schema + 1 on auth.users + 2 dropped historically)
**Edge Functions**: 3

---

## Tables

### 1. usuarios

**Purpose**: Extended user profile linked 1:1 to auth.users. Created automatically via `handle_new_user()` trigger on auth.users INSERT.

| Column | Type | Nullable | Purpose |
|--------|------|----------|---------|
| id | uuid | NOT NULL (PK) | FK → auth.users.id |
| correo | text | nullable | User email |
| nombre | text | nullable | Full name |
| apodo | text | nullable | Display nickname |
| modelo_moto | text | nullable | Motorcycle model |
| foto_perfil_url | text | nullable | Avatar URL (avatars bucket) |
| created_at | timestamptz | NOT NULL | Creation timestamp |
| updated_at | timestamptz | nullable | Last update (maintained by trigger) |

**Notes**: `color_mapa` and other unused columns were removed in migrations `drop_unused_columns_usuarios` (2026-03-04) and `remove_color_mapa` (2026-03-15). Duplicate RLS policies coexist — safe but redundant.

---

### 2. grupos_ruta

**Purpose**: Motorcycle riding groups. Each group has a unique 6-character alphanumeric invitation code.

| Column | Type | Nullable | Purpose |
|--------|------|----------|---------|
| id | uuid | NOT NULL (PK) | Group identifier |
| nombre | text | NOT NULL | Group name |
| descripcion | text | nullable | Group description |
| codigo_invitacion | text | UNIQUE NOT NULL | 6-char code for joining |
| creado_por | uuid | NOT NULL (FK → usuarios) | Creator |
| activo | boolean | NOT NULL | Active status flag |
| foto_url | text | nullable | Group photo (grupos bucket) |
| created_at | timestamptz | NOT NULL | Creation timestamp |
| updated_at | timestamptz | nullable | Last update |

**Notes**: Creator is automatically inserted into `miembros_grupo` as admin via `agregar_creador_como_admin()` trigger on INSERT. UPDATE RLS policy is `true` — overly permissive (see RLS section).

---

### 3. miembros_grupo

**Purpose**: Group membership. Tracks which users belong to which groups and their admin status.

| Column | Type | Nullable | Purpose |
|--------|------|----------|---------|
| id | uuid | NOT NULL (PK) | Membership record ID |
| grupo_id | uuid | NOT NULL (FK → grupos_ruta) | Group reference |
| usuario_id | uuid | NOT NULL (FK → usuarios) | Member reference |
| es_admin | boolean | NOT NULL DEFAULT false | Admin flag |
| fecha_union | timestamptz | nullable | When user joined |
| created_at | timestamptz | NOT NULL | Record creation timestamp |

**Notes**: All RLS policies are `true` — permissive. Relies on application-level logic. Updated in migration `rls_miembros_grupo_replace_all_policy` (2026-03-20).

---

### 4. solicitudes_grupo

**Purpose**: Join requests for groups. Users request membership; admins approve or reject.

| Column | Type | Nullable | Purpose |
|--------|------|----------|---------|
| id | uuid | NOT NULL (PK) | Request ID |
| grupo_id | uuid | NOT NULL (FK → grupos_ruta) | Target group |
| usuario_id | uuid | NOT NULL (FK → usuarios) | Requesting user |
| estado | text | NOT NULL | pendiente / aprobada / rechazada |
| motivo_rechazo | text | nullable | Rejection reason |
| created_at | timestamptz | NOT NULL | Request timestamp |
| updated_at | timestamptz | nullable | Last status change |

---

### 5. usuarios_bloqueados_grupo

**Purpose**: Blocked users per group. Blocked users cannot rejoin or participate in sessions.

| Column | Type | Nullable | Purpose |
|--------|------|----------|---------|
| id | uuid | NOT NULL (PK) | Block record ID |
| grupo_id | uuid | NOT NULL (FK → grupos_ruta) | Group where blocked |
| usuario_id | uuid | NOT NULL (FK → usuarios) | Blocked user |
| bloqueado_por | uuid | NOT NULL (FK → usuarios) | Admin who applied the block |
| motivo | text | nullable | Block reason |
| created_at | timestamptz | NOT NULL | Block timestamp |

---

### 6. eventos

**Purpose**: Events organized by users. Events are linked to groups via the `evento_grupos` junction table. Direct `grupo_id` was removed.

| Column | Type | Nullable | Purpose |
|--------|------|----------|---------|
| id | uuid | NOT NULL (PK) | Event ID |
| titulo | text | NOT NULL | Event title |
| descripcion | text | nullable | Event description |
| fecha | timestamptz | NOT NULL | Event date/time |
| punto_encuentro | text | nullable | Meeting point name (made nullable 2026-03-05) |
| punto_encuentro_lat | float8 | nullable | Meeting point latitude |
| punto_encuentro_lng | float8 | nullable | Meeting point longitude |
| destino | text | nullable | Destination name |
| destino_lat | float8 | nullable | Destination latitude |
| destino_lng | float8 | nullable | Destination longitude |
| organizer_id | uuid | nullable (FK → usuarios) | Organizer user |
| creado_por | uuid | NOT NULL (FK → usuarios) | Creator — used for RLS ownership |
| foto_url | text | nullable | Event cover photo (eventos bucket) |
| max_participantes | integer | nullable | Optional participant cap |
| created_at | timestamptz | NOT NULL | Creation timestamp |
| updated_at | timestamptz | nullable | Last update |
| status | text | nullable | Event status |
| requires_approval | boolean | nullable | Whether joining requires approval |
| is_public | boolean | nullable | Public visibility flag |
| participants_count | integer | nullable | Denormalized count, maintained by trigger |
| grupo_nombre | text | nullable | **DEPRECATED** — replaced by evento_grupos relation |

**Notes**: Direct `grupo_id` column was removed in `drop_eventos_grupo_id_update_rls` (2026-03-07). Groups linked via `evento_grupos` only.

---

### 7. evento_grupos

**Purpose**: Many-to-many junction table linking events to groups.

| Column | Type | Nullable | Purpose |
|--------|------|----------|---------|
| id | uuid | NOT NULL (PK) | Junction record ID |
| evento_id | uuid | NOT NULL (FK → eventos) | Event reference |
| grupo_id | uuid | NOT NULL (FK → grupos_ruta) | Group reference |

**Notes**: Created in migration `create_evento_grupos_table` (2026-03-05). RLS infinite recursion was fixed in `fix_evento_grupos_rls_infinite_recursion` (2026-03-07) by using the SECURITY DEFINER function `is_event_creator()`.

---

### 8. participantes_eventos

**Purpose**: Event participation records. Tracks attendance state per user per event.

| Column | Type | Nullable | Purpose |
|--------|------|----------|---------|
| id | uuid | NOT NULL (PK) | Participation record ID |
| evento_id | uuid | NOT NULL (FK → eventos) | Event reference |
| usuario_id | uuid | NOT NULL (FK → usuarios) | Participant |
| estado_asistencia | text | nullable | Attendance state |
| created_at | timestamptz | NOT NULL | Join timestamp |
| updated_at | timestamptz | nullable | Last update |

---

### 9. talleres

**Purpose**: Motorcycle workshops and service shops. Includes PostGIS geographic column for proximity search.

| Column | Type | Nullable | Purpose |
|--------|------|----------|---------|
| id | uuid | NOT NULL (PK) | Workshop ID |
| nombre | text | NOT NULL | Workshop name |
| direccion | text | nullable | Street address |
| telefono | text | nullable | Phone number |
| horario | text | nullable | Operating hours |
| latitud | float8 | NOT NULL | Latitude coordinate |
| longitud | float8 | NOT NULL | Longitude coordinate |
| ubicacion | geography(Point,4326) | nullable | PostGIS point — auto-generated by trigger from latitud/longitud |
| creado_por | uuid | nullable (FK → usuarios) | Creator |
| created_at | timestamptz | NOT NULL | Creation timestamp |
| updated_at | timestamptz | nullable | Last update |

**Notes**: Unused columns were removed in `drop_unused_talleres_columns` (2026-03-07). The `ubicacion` PostGIS column is maintained automatically by `actualizar_ubicacion_taller()` trigger on INSERT and UPDATE. `buscar_talleres_cercanos()` was fixed to use real columns + Haversine in migration 2026-03-20.

---

### 10. rutas_realizadas

**Purpose**: Saved routes created or recorded by users.

| Column | Type | Nullable | Purpose |
|--------|------|----------|---------|
| id | uuid | NOT NULL (PK) | Route ID |
| usuario_id | uuid | NOT NULL (FK → usuarios) | Route owner |
| nombre | text | NOT NULL | Route name |
| descripcion | text | nullable | Route description |
| puntos | jsonb | nullable | Array of lat/lng waypoints |
| distancia_km | float8 | nullable | Total distance in kilometers |
| duracion_minutos | integer | nullable | Estimated duration in minutes |
| tipo | text | nullable | Route type (added 2026-03-16) |
| created_at | timestamptz | NOT NULL | Creation timestamp |
| updated_at | timestamptz | nullable | Last update |

**Notes**: `dificultad`, `creador_nombre`, and other unused columns were removed in migrations on 2026-03-07.

---

### 11. sesiones_ruta_activa

**Purpose**: Active group riding sessions. A session belongs to a group and optionally references a saved route.

| Column | Type | Nullable | Purpose |
|--------|------|----------|---------|
| id | uuid | NOT NULL (PK) | Session ID |
| grupo_id | uuid | NOT NULL (FK → grupos_ruta) | Owning group |
| ruta_id | uuid | nullable (FK → rutas_realizadas) | Optional base route |
| nombre_sesion | text | NOT NULL | Session name |
| descripcion | text | nullable | Session description |
| estado | text | NOT NULL | activa / pausada / finalizada |
| iniciada_por | uuid | NOT NULL (FK → usuarios) | Session leader |
| fecha_inicio | timestamptz | NOT NULL | Start time |
| fecha_fin | timestamptz | nullable | End time |
| created_at | timestamptz | NOT NULL | Creation timestamp |
| updated_at | timestamptz | nullable | Last update |

**Notes**: Session creator is automatically inserted into `participantes_sesion` with `estado_aprobacion='aprobado'` via `aprobar_creador_sesion()` trigger on INSERT.

---

### 12. participantes_sesion

**Purpose**: Tracks all participants in a session with approval state and real-time tracking status.

| Column | Type | Nullable | Purpose |
|--------|------|----------|---------|
| id | uuid | NOT NULL (PK) | Participation record ID |
| sesion_id | uuid | NOT NULL (FK → sesiones_ruta_activa) | Session reference |
| usuario_id | uuid | NOT NULL (FK → usuarios) | Participant |
| estado_aprobacion | text | NOT NULL | pendiente / aprobado / rechazado |
| tracking_activo | boolean | NOT NULL DEFAULT false | Whether GPS tracking is currently active |
| conexion_perdida | boolean | NOT NULL DEFAULT false | Whether connection was lost (added 2026-03-18) |
| fecha_solicitud | timestamptz | NOT NULL | Request timestamp |
| fecha_aprobacion | timestamptz | nullable | Approval timestamp |
| aprobado_por | uuid | nullable (FK → usuarios) | Who approved this participant |
| created_at | timestamptz | NOT NULL | Record creation |
| updated_at | timestamptz | nullable | Last update |

**Notes**: `REPLICA IDENTITY FULL` was set on this table (migration 2026-03-19) to provide full row data in Supabase Realtime DELETE events.

---

### 13. rutas_sesion

**Purpose**: Route shared within a group session. Only one route per session (UNIQUE constraint on sesion_id).

| Column | Type | Nullable | Purpose |
|--------|------|----------|---------|
| id | uuid | NOT NULL (PK) | Shared route ID |
| sesion_id | uuid | NOT NULL UNIQUE (FK → sesiones_ruta_activa) | Session — enforces one route per session |
| compartida_por | uuid | NOT NULL (FK → usuarios) | Who shared the route |
| destino_nombre | text | NOT NULL | Destination name |
| destino_lat | float8 | NOT NULL | Destination latitude |
| destino_lng | float8 | NOT NULL | Destination longitude |
| ruta_polyline | text | NOT NULL | Encoded polyline string |
| puntos_intermedios | jsonb | nullable | Optional intermediate waypoints |
| created_at | timestamptz | NOT NULL | Share timestamp |
| updated_at | timestamptz | nullable | Last update |

---

### 14. ubicaciones_tiempo_real

**Purpose**: Real-time location updates from participants during a session. Subscribed to via Supabase Realtime in `MapaCompartidoScreen`.

| Column | Type | Nullable | Purpose |
|--------|------|----------|---------|
| id | uuid | NOT NULL (PK) | Location record ID |
| sesion_id | uuid | NOT NULL (FK → sesiones_ruta_activa) | Session reference |
| usuario_id | uuid | NOT NULL (FK → usuarios) | User being tracked |
| latitud | float8 | NOT NULL | Current latitude |
| longitud | float8 | NOT NULL | Current longitude |
| velocidad_kmh | float8 | nullable | Speed in km/h |
| heading | float8 | nullable | Direction in degrees (0–360) |
| ultima_actualizacion | timestamptz | NOT NULL | Timestamp of this GPS fix |
| created_at | timestamptz | NOT NULL | Record creation timestamp |

---

### 15. sesiones_navegacion

**Purpose**: Individual turn-by-turn navigation sessions. Persists route steps, progress, and state. Can be optionally linked to a group session.

| Column | Type | Nullable | Purpose |
|--------|------|----------|---------|
| id | uuid | NOT NULL (PK) | Navigation session ID |
| usuario_id | uuid | NOT NULL (FK → usuarios) | Navigator |
| sesion_grupal_id | uuid | nullable (FK → sesiones_ruta_activa) | Optional group session link |
| origen_lat | float8 | NOT NULL | Origin latitude |
| origen_lng | float8 | NOT NULL | Origin longitude |
| destino_lat | float8 | NOT NULL | Destination latitude |
| destino_lng | float8 | NOT NULL | Destination longitude |
| destino_nombre | text | NOT NULL | Destination name |
| pasos | jsonb | NOT NULL | Array of NavigationStep objects |
| polyline_completa | jsonb | NOT NULL | Full route polyline points array |
| estado | text | NOT NULL | planning / navigating / paused / completed / cancelled / offRoute |
| distancia_total_metros | float8 | NOT NULL | Total route distance in meters |
| duracion_total_segundos | integer | NOT NULL | Estimated total duration |
| paso_actual | integer | NOT NULL DEFAULT 0 | Current step index |
| distancia_recorrida_metros | float8 | NOT NULL DEFAULT 0 | Progress in meters |
| created_at | timestamptz | NOT NULL | Session start timestamp |
| updated_at | timestamptz | nullable | Last update |

---

### 16. progreso_navegacion_tiempo_real

**Purpose**: Real-time navigation progress broadcast to group members. Streamed via Supabase Realtime.

| Column | Type | Nullable | Purpose |
|--------|------|----------|---------|
| id | uuid | NOT NULL (PK) | Progress record ID |
| sesion_navegacion_id | uuid | NOT NULL (FK → sesiones_navegacion) | Navigation session (NOT NULL enforced 2026-03-20) |
| usuario_id | uuid | NOT NULL (FK → usuarios) | Navigator (NOT NULL enforced 2026-03-20) |
| paso_actual | integer | nullable | Current step index |
| ubicacion_lat | float8 | nullable | Current latitude |
| ubicacion_lng | float8 | nullable | Current longitude |
| distancia_siguiente_paso | float8 | nullable | Distance to next maneuver in meters |
| eta_segundos | integer | nullable | Estimated seconds to destination |
| distancia_restante_metros | float8 | nullable | Remaining route distance in meters |
| ultima_actualizacion | timestamptz | nullable | Timestamp of last update |

---

### 17. comentarios_comunidad

**Purpose**: Social feed posts. Despite the table name, this is the posts table — not a comments table. Supports multiple content types.

| Column | Type | Nullable | Purpose |
|--------|------|----------|---------|
| id | uuid | NOT NULL (PK) | Post ID |
| usuario_id | uuid | NOT NULL (FK → usuarios) | Post author |
| tipo | text | NOT NULL | texto / imagen / video / ruta_compartida / evento_compartido |
| contenido | text | nullable | Text content of post |
| media_url | text | nullable | Media URL (posts bucket) |
| referencia_id | uuid | nullable | FK to referenced route or event record |
| created_at | timestamptz | NOT NULL | Post creation timestamp |
| updated_at | timestamptz | nullable | Last update |

**Notes**: `actualizar_likes_count()` and `actualizar_comentarios_count()` functions are defined but a likes/comments feature is not implemented in the UI.

---

### 18. fcm_tokens

**Purpose**: Firebase Cloud Messaging device tokens for push notifications. One record per device registration.

| Column | Type | Nullable | Purpose |
|--------|------|----------|---------|
| id | uuid | NOT NULL (PK) | Token record ID |
| usuario_id | uuid | NOT NULL (FK → usuarios) | Token owner |
| token | text | NOT NULL UNIQUE | FCM device token |
| created_at | timestamptz | NOT NULL | Registration timestamp |
| updated_at | timestamptz | nullable | Last update |

---

## Row-Level Security Policies

### usuarios

| Policy | Operation | Condition |
|--------|-----------|-----------|
| Public SELECT | SELECT | `true` |
| Own record SELECT | SELECT | `auth.uid() = id` |
| Insert own (1) | INSERT | `id = auth.uid()` |
| Insert own (2) | INSERT | `auth.uid() = id` — duplicate, same effect |
| Update own (1) | UPDATE | `id = auth.uid()` |
| Update own (2) | UPDATE | `auth.uid() = id` — duplicate, same effect |

**Note**: Duplicate INSERT and UPDATE policies coexist from separate migrations. Functionally safe but should be consolidated.

---

### grupos_ruta

| Policy | Operation | Condition |
|--------|-----------|-----------|
| Public SELECT | SELECT | `true` |
| Create own | INSERT | `creado_por = auth.uid()` |
| Update any | UPDATE | `true` — **OVERLY PERMISSIVE** |
| Delete own | DELETE | `creado_por = auth.uid()` |

**WARNING**: The UPDATE policy allows any authenticated user to update any group record. Application-level checks must enforce ownership until this is fixed.

---

### miembros_grupo

| Policy | Operation | Condition |
|--------|-----------|-----------|
| Public SELECT | SELECT | `true` — **PERMISSIVE** |
| Public INSERT | INSERT | `true` — **PERMISSIVE** |
| Public DELETE | DELETE | `true` — **PERMISSIVE** |

**WARNING**: All three operations are unrestricted. Relies entirely on application-level logic to prevent unauthorized membership manipulation. Updated in migration `rls_miembros_grupo_replace_all_policy` (2026-03-20) but remains permissive.

---

### solicitudes_grupo

| Policy | Operation | Condition |
|--------|-----------|-----------|
| Own requests SELECT | SELECT | `usuario_id = auth.uid()` |
| Admin view SELECT | SELECT | User has `es_admin = true` in `miembros_grupo` for that group |
| Submit request INSERT | INSERT | `usuario_id = auth.uid()` |
| Admin UPDATE | UPDATE | User is group admin |
| Cancel own pending UPDATE | UPDATE | `usuario_id = auth.uid() AND estado = 'pendiente'` |
| Admin DELETE | DELETE | User is group admin |
| Delete own pending DELETE | DELETE | `usuario_id = auth.uid() AND estado = 'pendiente'` |

---

### usuarios_bloqueados_grupo

| Policy | Operation | Condition |
|--------|-----------|-----------|
| View own blocks SELECT | SELECT | `usuario_id = auth.uid()` |
| Admin view SELECT | SELECT | User is group admin |
| Admin or self INSERT | INSERT | User is group admin OR `usuario_id = auth.uid()` |
| Admin DELETE | DELETE | User is group admin |

---

### eventos

| Policy | Operation | Condition |
|--------|-----------|-----------|
| Public event SELECT | SELECT | `is_public = true` |
| Group member SELECT | SELECT | User is member of an associated group in `evento_grupos` |
| Own event SELECT | SELECT | `creado_por = auth.uid()` |
| Create INSERT | INSERT | `creado_por = auth.uid()` |
| Update own UPDATE | UPDATE | `creado_por = auth.uid()` |
| Delete own DELETE | DELETE | `creado_por = auth.uid()` |

---

### evento_grupos

| Policy | Operation | Condition |
|--------|-----------|-----------|
| Public SELECT | SELECT | `true` |
| Event creator ALL | ALL | `is_event_creator(evento_id)` — uses SECURITY DEFINER function to avoid RLS recursion |

---

### participantes_eventos

| Policy | Operation | Condition |
|--------|-----------|-----------|
| Public SELECT | SELECT | `true` (effectively) |
| Own INSERT | INSERT | `auth.uid() = usuario_id` |
| Own UPDATE | UPDATE | `auth.uid() = usuario_id` |
| Own or creator DELETE | DELETE | `auth.uid() = usuario_id` OR event creator |

---

### talleres

| Policy | Operation | Condition |
|--------|-----------|-----------|
| Public SELECT | SELECT | `true` |
| Own INSERT | INSERT | `creado_por = auth.uid()` |
| Own UPDATE | UPDATE | `creado_por = auth.uid()` |
| Own DELETE | DELETE | `creado_por = auth.uid()` |

---

### rutas_realizadas

| Policy | Operation | Condition |
|--------|-----------|-----------|
| Public SELECT | SELECT | `true` |
| Own INSERT | INSERT | `auth.uid() = usuario_id` |
| Own UPDATE | UPDATE | `auth.uid() = usuario_id` |
| Own DELETE | DELETE | `auth.uid() = usuario_id` |

---

### sesiones_ruta_activa

| Policy | Operation | Condition |
|--------|-----------|-----------|
| Member or group SELECT | SELECT | `iniciada_por = auth.uid()` OR `id IN (SELECT sesion_id FROM participantes_sesion WHERE usuario_id = auth.uid())` OR `grupo_id IN (SELECT grupo_id FROM miembros_grupo WHERE usuario_id = auth.uid())` — expanded in migration 2026-03-21 |
| Leader INSERT | INSERT | WITH CHECK: `iniciada_por = auth.uid()` |
| Leader or admin UPDATE | UPDATE | USING: `iniciada_por = auth.uid()` OR `EXISTS (SELECT 1 FROM miembros_grupo WHERE grupo_id = sesiones_ruta_activa.grupo_id AND usuario_id = auth.uid() AND es_admin = true)` — expanded in migration 2026-03-21 |
| Leader DELETE | DELETE | `iniciada_por = auth.uid()` |

---

### participantes_sesion

| Policy | Operation | Condition |
|--------|-----------|-----------|
| Public SELECT | SELECT | `true` |
| Own INSERT | INSERT | `usuario_id = auth.uid()` |
| Own or leader UPDATE | UPDATE | `usuario_id = auth.uid()` OR session leader |
| Own or leader DELETE | DELETE | `usuario_id = auth.uid()` OR session leader |

---

### rutas_sesion

| Policy | Operation | Condition |
|--------|-----------|-----------|
| Public SELECT | SELECT | `true` |
| Leader INSERT | INSERT | `compartida_por = auth.uid()` AND session was started by `auth.uid()` |
| Owner or leader UPDATE | UPDATE | `compartida_por = auth.uid()` OR session leader |
| Owner or leader DELETE | DELETE | `compartida_por = auth.uid()` OR session leader |

---

### ubicaciones_tiempo_real

| Policy | Operation | Condition |
|--------|-----------|-----------|
| Public SELECT | SELECT | `true` |
| Own INSERT | INSERT | `usuario_id = auth.uid()` |
| Own UPDATE | UPDATE | `usuario_id = auth.uid()` |
| Own DELETE | DELETE | `usuario_id = auth.uid()` |

---

### sesiones_navegacion

| Policy | Operation | Condition |
|--------|-----------|-----------|
| Own SELECT | SELECT | `auth.uid() = usuario_id` |
| Own INSERT | INSERT | `auth.uid() = usuario_id` |
| Own UPDATE | UPDATE | `auth.uid() = usuario_id` |
| Own DELETE | DELETE | `auth.uid() = usuario_id` |

---

### progreso_navegacion_tiempo_real

| Policy | Operation | Condition |
|--------|-----------|-----------|
| Own or group member SELECT | SELECT | `auth.uid() = usuario_id` OR user is member of the group linked via `sesiones_navegacion → sesiones_ruta_activa → miembros_grupo` |
| Own INSERT | INSERT | `auth.uid() = usuario_id` |
| Own UPDATE | UPDATE | `auth.uid() = usuario_id` |
| Own DELETE | DELETE | `auth.uid() = usuario_id` |

---

### comentarios_comunidad

| Policy | Operation | Condition |
|--------|-----------|-----------|
| Public SELECT | SELECT | `true` |
| Own INSERT | INSERT | `auth.uid() = usuario_id` |
| Own UPDATE | UPDATE | `auth.uid() = usuario_id` |
| Own DELETE | DELETE | `auth.uid() = usuario_id` |

---

### fcm_tokens

| Policy | Operation | Condition |
|--------|-----------|-----------|
| Own ALL | ALL | `auth.uid() = usuario_id` |

---

## Triggers

### Triggers on public schema tables (17)

| # | Trigger Name | Table | Timing | Event | Function |
|---|-------------|-------|--------|-------|----------|
| 1 | on_usuarios_updated | usuarios | BEFORE | UPDATE | handle_updated_at() |
| 2 | trigger_agregar_creador_admin | grupos_ruta | AFTER | INSERT | agregar_creador_como_admin() |
| 3 | update_grupos_ruta_updated_at | grupos_ruta | BEFORE | UPDATE | update_updated_at_column() |
| 4 | trigger_participants_count | participantes_eventos | AFTER | INSERT, UPDATE, DELETE | actualizar_participants_count() |
| 5 | trigger_notify_new_event | eventos | AFTER | INSERT | notify_new_event() |
| 6 | trigger_eventos_updated_at | eventos | BEFORE | UPDATE | actualizar_updated_at() |
| 7 | trigger_member_joined | participantes_sesion | AFTER | UPDATE | notify_member_joined() |
| 8 | trigger_participantes_updated_at | participantes_sesion | BEFORE | UPDATE | actualizar_updated_at() |
| 9 | trigger_rutas_updated_at | rutas_realizadas | BEFORE | UPDATE | actualizar_updated_at() |
| 10 | trigger_sesiones_nav_updated_at | sesiones_navegacion | BEFORE | UPDATE | actualizar_updated_at() |
| 11 | trigger_aprobar_creador | sesiones_ruta_activa | AFTER | INSERT | aprobar_creador_sesion() |
| 12 | trigger_session_ended | sesiones_ruta_activa | AFTER | UPDATE | notify_session_ended() |
| 13 | trigger_session_started | sesiones_ruta_activa | AFTER | INSERT | notify_session_started() |
| 14 | update_sesiones_ruta_updated_at | sesiones_ruta_activa | BEFORE | UPDATE | update_updated_at_column() |
| 15 | trigger_talleres_ubicacion | talleres | BEFORE | INSERT, UPDATE | actualizar_ubicacion_taller() |
| 16 | trigger_talleres_updated_at | talleres | BEFORE | UPDATE | actualizar_updated_at() |
| 17 | trigger_posts_updated_at | comentarios_comunidad | BEFORE | UPDATE | actualizar_updated_at() |

### Trigger on auth schema (1)

| # | Trigger Name | Table | Timing | Event | Function |
|---|-------------|-------|--------|-------|----------|
| 18 | on_auth_user_created | auth.users | AFTER | INSERT | handle_new_user() |

---

## Functions

### Application Functions (public schema)

| Function | Parameters | Returns | Purpose | Active |
|----------|-----------|---------|---------|--------|
| handle_new_user() | — | trigger | Creates `usuarios` record after new auth.users INSERT | Yes |
| handle_updated_at() | — | trigger | Sets `updated_at = now()` — variant 1 | Yes |
| actualizar_updated_at() | — | trigger | Sets `updated_at = now()` — variant 2 | Yes |
| update_updated_at_column() | — | trigger | Sets `updated_at = now()` — variant 3 | Yes |
| agregar_creador_como_admin() | — | trigger | Inserts group creator into `miembros_grupo` with `es_admin = true` | Yes |
| aprobar_creador_sesion() | — | trigger | Inserts session creator into `participantes_sesion` with `estado_aprobacion = 'aprobado'` | Yes |
| generar_codigo_invitacion() | — | text | Generates unique 6-char alphanumeric invitation code for groups | Yes |
| buscar_talleres_cercanos() | lat FLOAT, lng FLOAT, radio_metros FLOAT | SETOF talleres | Haversine distance search returning workshops within radius | Yes |
| is_event_creator() | evento_id UUID | boolean | SECURITY DEFINER — checks `auth.uid() = creado_por` for event; avoids RLS recursion in evento_grupos | Yes |
| is_grupo_admin() | user_id UUID, grupo_id UUID | boolean | Checks `es_admin = true` in `miembros_grupo` | Yes |
| is_grupo_member() | user_id UUID, grupo_id UUID | boolean | Checks membership existence in `miembros_grupo` | Yes |
| get_user_grupo_ids() | user_id UUID | UUID[] | Returns array of grupo_ids for a given user | Yes |
| obtener_conteo_participantes() | evento_id UUID | record | Returns participant count breakdown by attendance status | Yes |
| contar_participantes_por_estado() | sesion_id UUID, estado text | integer | Counts session participants matching a given approval state | Yes |
| actualizar_participants_count() | — | trigger | Updates `eventos.participants_count` denormalized field | Yes |
| actualizar_ubicacion_taller() | — | trigger | Auto-generates PostGIS geography point from `latitud`/`longitud` columns | Yes |
| notify_new_event() | — | trigger | Calls `send-event-notification` edge function via pg_net | Yes |
| notify_session_started() | — | trigger | Calls `send-session-notification` with `event_type = 'session_started'` | Yes |
| notify_session_ended() | — | trigger | Calls `send-session-notification` with `event_type = 'session_ended'` | Yes |
| notify_member_joined() | — | trigger | Calls `send-session-notification` with `event_type = 'member_joined'` | Yes |
| actualizar_comentarios_count() | — | trigger | Defined but not actively triggered; comments feature not in UI | Inactive |
| actualizar_likes_count() | — | trigger | Defined but not actively triggered; likes feature not in UI | Inactive |

---

## Edge Functions

### 1. send-session-notification

**Purpose**: Sends push notifications for group session lifecycle events.

**Handled `event_type` values**:
- `session_started` — notifies group members a new session has started
- `session_ended` — notifies session participants the session has ended
- `member_joined` — notifies the session leader that a member joined
- `sos` — emergency alert broadcast to all session participants

**Notification channel**: `sesiones_channel` (IMPORTANCE_HIGH — pre-created in MainActivity.kt)

**Auth**: Firebase service account JWT, sends via FCM v1 API.

**Invoked by**: `notify_session_started()`, `notify_session_ended()`, `notify_member_joined()` database triggers + direct HTTP call for SOS from client.

---

### 2. send-event-notification

**Purpose**: Sends push notifications when a new event is created.

**Handled `event_type` values**:
- `new_event` — notifies all members of the associated groups

**Invoked by**: `notify_new_event()` database trigger (AFTER INSERT on `eventos`).

---

### 3. send-event-reminders

**Purpose**: Sends event reminder notifications to participants.

**Schedule**: Scheduled via `pg_cron`. Sends reminders at 24 hours and 2 hours before each event's start time.

**Invoked by**: pg_cron scheduled job — not a database trigger.

---

## Views

### 1. vista_participantes_sesion

**Base tables**: `participantes_sesion` JOIN `usuarios`

**Purpose**: Enriched participant list for a session. Returns participant approval state, tracking status, and connection state alongside user display data (nombre, apodo, foto_perfil_url).

---

### 2. vista_progreso_navegacion_actual

**Base tables**: `progreso_navegacion_tiempo_real` JOIN `sesiones_navegacion` JOIN `usuarios`

**Purpose**: Real-time navigation progress enriched with user profile info and navigation session context. Used for displaying group member navigation status in `MapaCompartidoScreen`.

---

### 3. vista_solicitudes_grupo

**Base tables**: `solicitudes_grupo` JOIN `usuarios`

**Purpose**: Group join requests enriched with requesting user profile data. Used in the pending requests dialog shown to group admins and session leaders.

---

### 4. vista_ubicaciones_sesion_actual

**Base tables**: `ubicaciones_tiempo_real` JOIN `usuarios` JOIN `participantes_sesion`

**Purpose**: Real-time location updates for all approved participants in a session, enriched with user display info and current tracking/connection status.

---

## Cron Jobs

| Job | Schedule | Target | Purpose |
|-----|----------|--------|---------|
| send-event-reminders | Periodic (pg_cron) | send-event-reminders edge function | Sends 24h and 2h pre-event reminders to participants |

---

## Migration History

| # | Migration Name | Date Applied |
|---|---------------|-------------|
| 1 | drop_unused_tables_and_views | 2026-03-04 |
| 2 | drop_unused_columns_usuarios | 2026-03-04 |
| 3 | alter_eventos_punto_encuentro_nullable | 2026-03-05 |
| 4 | create_evento_grupos_table | 2026-03-05 |
| 5 | session_notification_triggers | 2026-03-06 |
| 6 | drop_unused_talleres_columns | 2026-03-07 |
| 7 | drop_rutas_realizadas_unused_columns | 2026-03-07 |
| 8 | drop_eventos_grupo_id_update_rls | 2026-03-07 |
| 9 | drop_rutas_realizadas_dificultad_creador_nombre | 2026-03-07 |
| 10 | fix_notify_new_event_grupo_id | 2026-03-07 |
| 11 | fix_evento_grupos_rls_infinite_recursion | 2026-03-07 |
| 12 | remove_color_mapa | 2026-03-15 |
| 13 | add_tipo_to_rutas_realizadas | 2026-03-16 |
| 14 | add_conexion_perdida_to_participantes_sesion | 2026-03-18 |
| 15 | replica_identity_full_participantes | 2026-03-19 |
| 16 | drop_trigger_duplicado_usuarios_updated_at | 2026-03-20 |
| 17 | add_not_null_progreso_navegacion_tiempo_real | 2026-03-20 |
| 18 | drop_rls_all_sesiones_ubicaciones | 2026-03-20 |
| 19 | replace_buscar_talleres_cercanos_drop_recreate | 2026-03-20 |
| 20 | rls_grupos_ruta_replace_all_policy | 2026-03-20 |
| 21 | rls_miembros_grupo_replace_all_policy | 2026-03-20 |
| 22 | fix_rls_sesiones_ruta_activa_miembros_grupo | 2026-03-21 |
| 23 | fix_rls_update_sesiones_ruta_activa_admins | 2026-03-21 |
