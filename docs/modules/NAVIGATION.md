# Navigation Module (Turn-by-Turn)

**Files**:
- `lib/presentation/views/navigation/navigation_screen.dart`
- `lib/presentation/blocs/routes/navigation/navigation_bloc.dart`
- `lib/presentation/blocs/routes/navigation/navigation_state.dart`
- `lib/data/services/navigation/google_directions_service.dart`
- `lib/services/navigation_tracking_service.dart`
- `lib/services/navigation_voice_service.dart`
- `lib/data/models/navigation_step.dart`
- `lib/domain/usecases/navigation/` (6 use cases)
- `lib/data/repositories/navigation_repository.dart`

---

## Two Navigation Contexts

### 1. Individual Navigation (NavigationScreen + NavigationBloc)

Used when a user navigates a saved route independently, outside of a group session.

- Entry point: `navigation_screen.dart`
- Driven by `NavigationBloc`
- Full UseCase layer (the only module in the app with this)
- Route fetched from Google Directions API
- Progress persisted to `sesiones_navegacion` and optionally broadcast to `progreso_navegacion_tiempo_real`
- Completed routes can be saved to `rutas_realizadas`

### 2. Group Session Navigation (MapaCompartidoScreen local state)

Used when a session has an active shared route (`rutas_sesion` record) and the leader starts navigation.

- Entry point: `mapa_compartido_screen.dart` (StatefulWidget)
- Navigation state managed in local `_navigationSteps` variable — no BLoC
- `_navigationSteps == null` means no active navigation; `!= null` means navigation is active
- Voice guidance and off-route detection operate the same as individual navigation
- Progress streamed to group members via `progreso_navegacion_tiempo_real` Realtime subscription

---

## NavigationBloc

**Location**: `lib/presentation/blocs/routes/navigation/navigation_bloc.dart`

### Events

| Event | Purpose |
|-------|---------|
| StartNavigation | Begins navigation — triggers route fetch and session creation |
| UpdateProgress | Called on each GPS fix — advances step, updates distance |
| PauseNavigation | Pauses location tracking and sets estado = 'paused' |
| ResumeNavigation | Resumes from paused state |
| EndNavigation | Completes or cancels session, optionally saves route |
| RecalculateRoute | Triggered after off-route detection — fetches new route from current position |

### States

| State | Meaning |
|-------|---------|
| NavigationInitial | No active navigation |
| NavigationLoading | Route being fetched or session initializing |
| NavigationActive | Navigation in progress — carries current step, distance, ETA |
| NavigationPaused | Tracking suspended |
| NavigationCompleted | Destination reached or manually ended |
| NavigationError | Error state with message |
| NavigationOffRoute | Off-route detected, awaiting recalculation |

### Dependencies

NavigationBloc is instantiated in `navigation_screen.dart` with all dependencies injected:

- `StartNavigationUseCase`
- `UpdateNavigationProgressUseCase`
- `PauseNavigationUseCase`
- `ResumeNavigationUseCase`
- `EndNavigationUseCase`
- `RecalculateRouteUseCase`
- `LocationTrackingService`
- `NavigationVoiceService`
- `NavigationTrackingService`

---

## UseCases (Navigation only)

Located in `lib/domain/usecases/navigation/`:

| UseCase | Key Operations |
|---------|---------------|
| StartNavigationUseCase | Calls GoogleDirectionsService; decodes step polylines; creates `sesiones_navegacion` record in Supabase |
| UpdateNavigationProgressUseCase | Snaps GPS position to polyline; determines current step; calculates remaining distance; upserts `progreso_navegacion_tiempo_real` |
| PauseNavigationUseCase | UPDATE `sesiones_navegacion.estado = 'paused'`; pauses LocationTrackingService |
| ResumeNavigationUseCase | UPDATE `sesiones_navegacion.estado = 'navigating'`; resumes LocationTrackingService |
| EndNavigationUseCase | UPDATE `sesiones_navegacion.estado = 'completed'` or `'cancelled'`; optionally INSERT into `rutas_realizadas` |
| RecalculateRouteUseCase | Calls GoogleDirectionsService from current GPS position to original destination; replaces current steps |

---

## GoogleDirectionsService

**Location**: `lib/data/services/navigation/google_directions_service.dart`

**Protocol**: HTTP — calls Google Directions API directly via `http` package. Does NOT use a Google Maps SDK for routing.

### Step Polylines (Critical Implementation Detail)

The service uses **step-level polylines**, not the overview polyline:

- Each step in the Directions API response has its own `polyline.points` encoded string.
- All step polylines are decoded individually and concatenated into a single list of `LatLng` points.
- This produces significantly more precision than using the overview polyline, which is a simplified approximation.
- The concatenated polyline is stored in `sesiones_navegacion.polyline_completa`.

### Response Model

`DirectionsResponse` — contains:
- `List<NavigationStep>` steps
- Total distance in meters
- Total duration in seconds
- Concatenated polyline points

---

## NavigationStep Model

**Location**: `lib/data/models/navigation_step.dart`

| Field | Type | Purpose |
|-------|------|---------|
| id | String | Step identifier |
| startLocation | LatLng | Step start GPS point |
| endLocation | LatLng | Step end GPS point |
| instruction | String | HTML-free instruction text (e.g. "Turn left onto Av. Insurgentes") |
| maneuver | String | Maneuver type (turn-left, turn-right, straight, etc.) |
| distanceMeters | double | Step distance in meters |
| durationSeconds | int | Step estimated duration |
| polylinePoints | List\<LatLng\> | Decoded step-level polyline points |

---

## NavigationTrackingService

**Location**: `lib/services/navigation_tracking_service.dart`

### Snap-to-Polyline

On each GPS position update, the service projects the user's position onto the nearest segment of the route polyline. This eliminates GPS noise and keeps the map marker on the road.

### Off-Route Detection

- Threshold: **50 meters** from the nearest polyline point.
- Time requirement: position must remain off-route for **3 consecutive seconds** before triggering.
- On detection: `NavigationBloc` receives `RecalculateRoute` event.
- The 3-second delay prevents false positives from momentary GPS jumps.

---

## NavigationVoiceService

**Location**: `lib/services/navigation_voice_service.dart`

**Engine**: `flutter_tts` package.

### Announcement Triggers

| Trigger | Distance / Condition |
|---------|---------------------|
| Approaching maneuver (far) | 200 meters from next step's end point |
| Approaching maneuver (near) | 50 meters from next step's end point |
| Step advance | When current step index increments |

Announcements use the `instruction` field from the upcoming `NavigationStep`. The service checks proximity on each position update and fires TTS only once per distance threshold (state tracked internally).

---

## NavigationProgress (Group Broadcast)

When navigating within a group session, progress is written to `progreso_navegacion_tiempo_real` on each GPS update:

| Field Written | Value |
|--------------|-------|
| sesion_navegacion_id | Current `sesiones_navegacion.id` |
| usuario_id | `auth.uid()` |
| paso_actual | Current step index |
| ubicacion_lat / ubicacion_lng | Snapped GPS position |
| distancia_siguiente_paso | Meters to next maneuver |
| eta_segundos | Estimated seconds to destination |
| distancia_restante_metros | Remaining route distance |
| ultima_actualizacion | `now()` |

Group members subscribed in `MapaCompartidoScreen` receive these updates via the `navigationProgress` StreamSubscription on `progreso_navegacion_tiempo_real`.

---

## Database Tables Used

### sesiones_navegacion

- One record per navigation session.
- `estado` values: `planning`, `navigating`, `paused`, `completed`, `cancelled`, `offRoute`.
- `pasos` (jsonb): full array of `NavigationStep` objects.
- `polyline_completa` (jsonb): concatenated step polyline points.
- `paso_actual` and `distancia_recorrida_metros` updated as user progresses.

### progreso_navegacion_tiempo_real

- Upserted on each GPS fix during active navigation.
- NOT NULL constraints on `sesion_navegacion_id` and `usuario_id` (enforced since migration 2026-03-20).
- SELECT RLS allows own user OR group members (via JOIN chain: `sesiones_navegacion → sesiones_ruta_activa → miembros_grupo`).

---

## RLS

### sesiones_navegacion

| Operation | Condition |
|-----------|-----------|
| SELECT | `auth.uid() = usuario_id` — private to the navigator |
| INSERT | `auth.uid() = usuario_id` |
| UPDATE | `auth.uid() = usuario_id` |
| DELETE | `auth.uid() = usuario_id` |

### progreso_navegacion_tiempo_real

| Operation | Condition |
|-----------|-----------|
| SELECT | `auth.uid() = usuario_id` OR user is group member via session chain |
| INSERT | `auth.uid() = usuario_id` |
| UPDATE | `auth.uid() = usuario_id` |
| DELETE | `auth.uid() = usuario_id` |

---

## Route Saving After Completion

When `EndNavigationUseCase` completes with status `completed` (destination reached), the app offers to save the route:

- INSERT into `rutas_realizadas` with `usuario_id`, `nombre` (destination name), `puntos` (array of waypoints traveled), `distancia_km`, `duracion_minutos`, and optional `tipo`.
- This is the same table used by the Routes module for saved/planned routes.
