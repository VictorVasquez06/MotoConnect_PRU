# Groups Module (Grupos)

**Screens**: `grupos_screen.dart`, `detalle_grupo_screen.dart`, `crear_grupo_screen.dart`, `editar_grupo_screen.dart`, `unirse_grupo_screen.dart`, `mapa_compartido_screen.dart`
**Repository**: `GrupoRepository`
**State**: GruposBloc for list/detail screens; `MapaCompartidoScreen` uses local StatefulWidget state

---

## Group Lifecycle

### Create a Group

1. User fills name, description, optional photo in `crear_grupo_screen.dart`.
2. `GrupoRepository` inserts into `grupos_ruta` with `creado_por = auth.uid()`.
3. Database trigger `trigger_agregar_creador_admin` fires → `agregar_creador_como_admin()` inserts creator into `miembros_grupo` with `es_admin = true`.
4. `generar_codigo_invitacion()` generates a unique 6-character alphanumeric code stored in `codigo_invitacion`.

### Invite Code Flow

- The invitation code is displayed in `detalle_grupo_screen.dart` for admins to share.
- `unirse_grupo_screen.dart` accepts a code input. Matching is done by querying `grupos_ruta WHERE codigo_invitacion = input`.
- After finding the group, a join request is submitted.

### Join Request Flow

1. User submits request → INSERT into `solicitudes_grupo` with `estado = 'pendiente'`.
2. Group admin sees pending requests via `solicitudes_pendientes_dialog.dart` (accessed from `detalle_grupo_screen.dart`).
3. Admin approves or rejects:
   - Approved: `estado` → `'aprobada'`, user is inserted into `miembros_grupo`.
   - Rejected: `estado` → `'rechazada'`, optional `motivo_rechazo` stored.

### Block a User

- Admin can block a member → INSERT into `usuarios_bloqueados_grupo`.
- Blocked users are excluded from group operations at the application level.
- The block record stores `bloqueado_por` (admin who acted) and optional `motivo`.

---

## Session Lifecycle

### Create a Session

1. Session leader (any approved group member) taps "Iniciar sesión" in `detalle_grupo_screen.dart`.
2. INSERT into `sesiones_ruta_activa` with `estado = 'activa'`, `iniciada_por = auth.uid()`.
3. Two triggers fire immediately:
   - `trigger_aprobar_creador` → `aprobar_creador_sesion()`: inserts leader into `participantes_sesion` with `estado_aprobacion = 'aprobado'`.
   - `trigger_session_started` → `notify_session_started()`: calls `send-session-notification` edge function to notify group members via FCM.
4. `MapaCompartidoScreen` opens.

### Join a Session

1. Member sees the active session in `detalle_grupo_screen.dart`.
2. Tapping "Unirse" → INSERT into `participantes_sesion` with `estado_aprobacion = 'pendiente'`.
3. `trigger_member_joined` fires on UPDATE → `notify_member_joined()`: notifies leader via FCM.
4. Leader approves in the participant panel → UPDATE `estado_aprobacion = 'aprobado'`.
5. Approved member's GPS tracking activates (`tracking_activo = true`).

### Finalize a Session

- Leader or admin taps "Finalizar sesión" in the participant panel.
- UPDATE `sesiones_ruta_activa.estado = 'finalizada'`, `fecha_fin = now()`.
- `trigger_session_ended` fires → `notify_session_ended()`: notifies all participants via FCM.
- All GPS streams are cancelled.

---

## MapaCompartidoScreen Internals

**File**: `lib/presentation/views/grupos/mapa_compartido_screen.dart`
**Type**: `StatefulWidget` — NOT BLoC-driven. Uses local state for real-time data because Supabase Realtime streams require direct subscription management in a widget lifecycle.

### 6 StreamSubscriptions

| # | Subscription | Source Table/Channel | Data |
|---|-------------|---------------------|------|
| 1 | participantes | `participantes_sesion` Realtime | Participant list, approval states, tracking flags |
| 2 | ubicaciones | `ubicaciones_tiempo_real` Realtime | Real-time GPS positions of all participants |
| 3 | navigationProgress | `progreso_navegacion_tiempo_real` Realtime | Navigation step progress per participant |
| 4 | rutaCompartida | `rutas_sesion` Realtime | Shared route polyline for the session |
| 5 | estadoSesion | `sesiones_ruta_activa` Realtime | Session state changes (activa/pausada/finalizada) |
| 6 | conectado | Connectivity plugin stream | Local network connectivity detection |

All subscriptions are cancelled in `dispose()`.

### Connection States (`_EstadoConexion`)

Used to indicate each participant's GPS freshness based on `ultima_actualizacion` in `ubicaciones_tiempo_real`.

| State | Condition | Visual |
|-------|-----------|--------|
| `activo` | Last update < 60 seconds ago | Green indicator |
| `sinActualizacion` | Last update 60–180 seconds ago | Amber indicator |
| `sinConexion` | Last update > 180 seconds ago | Grey indicator |
| `pausado` | User manually paused tracking | Orange indicator |

### Role System

| Variable | Source | Meaning |
|----------|--------|---------|
| `_esLider` | `sesion.iniciada_por == currentUserId` | Session leader — full control |
| `_esAdminGrupo` | `miembros_grupo.es_admin == true` | Group admin — can manage session |
| `_estaAprobado` | `participantes_sesion.estado_aprobacion == 'aprobado'` | Approved to participate |

### AppBar

- Green pulsing dot when GPS tracking is active (`tracking_activo = true` for current user).
- "Solicitudes" button (only visible to `_esLider`) — opens `SolicitudesPendientesDialog`.
- `TextButton.icon` with label:
  - "Iniciar ruta" — when `_esLider` and no shared route exists.
  - "Cancelar ruta" — when `_esLider` and a shared route is active.
- **No overflow menu** — the top-right 3-dot menu was eliminated. All actions are in the participant panel.

### Participant Panel

Embedded, toggleable. Each participant row shows name, connection state indicator, and speed.

For the current user's own row (`esMiUsuario == true`), a 3-dot context menu appears with the following options:

| Action | Visibility Condition |
|--------|---------------------|
| "Pausar ubicación" / "Reanudar ubicación" | Always — toggles `tracking_activo` |
| "Finalizar viaje" | Only when `_navigationSteps != null` (active turn-by-turn navigation) |
| "SOS / Emergencia" | Always — calls `send-session-notification` with `event_type = 'sos'` |
| "Salir de la sesión" | Only for non-leader AND non-admin users |
| "Finalizar sesión" | Only for `_esLider` OR `_esAdminGrupo` |

### Navigation Within a Session

When a shared route exists (`rutas_sesion` record), the leader can start turn-by-turn navigation for the group. Navigation runs as **local state** within `MapaCompartidoScreen`:

- `_navigationSteps` — list of `NavigationStep` objects; `null` means no active navigation.
- Setting `_navigationSteps != null` activates navigation mode.
- Voice guidance is provided by `NavigationVoiceService` at 200m and 50m proximity.
- Off-route detection threshold: 3 seconds off the polyline (50-meter tolerance).
- Snap-to-polyline is applied for GPS precision on each position update.
- Progress is streamed to group members via `progreso_navegacion_tiempo_real` (visible in subscription 3).

---

## RLS Summary for Groups/Sessions

### Groups (`grupos_ruta`)
- SELECT: public (all authenticated users can read groups).
- INSERT: only creator (`creado_por = auth.uid()`).
- UPDATE: **true — any authenticated user can update any group** (known gap).
- DELETE: creator only.

### Group Members (`miembros_grupo`)
- All operations: `true` — fully permissive at DB level.

### Sessions (`sesiones_ruta_activa`)
- SELECT: session leader, participants, or any group member.
- INSERT: leader only (`iniciada_por = auth.uid()`).
- UPDATE: session leader OR group admin.
- DELETE: session leader only.

### Session Participants (`participantes_sesion`)
- SELECT: public.
- INSERT/UPDATE/DELETE: own record, or session leader.

---

## Edge Cases

### Approval Flow Race Condition
The leader's automatic approval via trigger (`aprobar_creador_sesion`) inserts into `participantes_sesion` before the screen subscribes. On screen open, the initial fetch retrieves the existing approved record.

### Connection Loss Detection
`conexion_perdida` flag in `participantes_sesion` (added migration 2026-03-18) is set to `true` by the application when a participant's `_EstadoConexion` transitions to `sinConexion`. This persists across reconnects and is visible to the leader.

### REPLICA IDENTITY FULL
`participantes_sesion` has `REPLICA IDENTITY FULL` (migration 2026-03-19). This ensures Supabase Realtime DELETE events include the full old row data, allowing the app to identify which participant was removed without an additional query.

### Single Route Per Session
`rutas_sesion.sesion_id` has a UNIQUE constraint. Attempting to share a second route requires deleting or replacing the existing record.
