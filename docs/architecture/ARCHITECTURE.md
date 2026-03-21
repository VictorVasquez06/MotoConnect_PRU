# MotoConnect — Architecture

**Version**: 1.2.1+1
**Flutter**: 3.35.3 / Dart SDK ^3.7.0
**Platform**: Android only (iOS, web, Linux, macOS, Windows removed)
**State Management**: flutter_bloc
**Backend**: Supabase (project: otxzwutudsruildrtuzy, region: us-east-2)

---

## Overview

MotoConnect uses a **partial Clean Architecture**. Only the Navigation module has a full UseCase layer. All other modules go from BLoC directly to a Repository or directly to Supabase — no intermediate use cases exist for them.

This is intentional: the UseCase layer was removed for non-Navigation modules during dead code cleanup (branch MotoConnect_1.2.0).

---

## Layer Structure

### 1. Presentation Layer (`lib/presentation/`)

- **Views** — Flutter Widgets (screens). Located in `lib/presentation/views/`.
- **BLoCs** — Business Logic Components. Located in `lib/presentation/blocs/`.
- Views subscribe to BLoC states and dispatch BLoC events.
- One exception: `MapaCompartidoScreen` is a `StatefulWidget` with local state — no BLoC drives it.

### 2. Domain Layer (`lib/domain/`) — Navigation module only

- **UseCases** — each encapsulates a single operation.
- Only the Navigation module has this layer. No use cases exist for Auth, Routes, Events, Community, Talleres, or Groups.

### 3. Data Layer (`lib/data/`)

- **Repositories** — abstract Supabase operations (4 repositories exist).
- **Models** — immutable data classes with `fromJson`/`toJson`/`copyWith`.
- **Services** (`lib/data/services/`) — API wrappers (GoogleDirectionsService, AuthApiService).

### 4. Services Layer (`lib/services/`)

Platform services that operate independently of the BLoC/repository pattern:
- LocationTrackingService
- NavigationVoiceService
- NavigationTrackingService
- MarkerStateManager
- NotificationService

### 5. Core Layer (`lib/core/`)

- `theme/` — AppTheme with light/dark themes, ThemeCubit
- `config/` — app configuration, environment values
- `constants/` — app-wide constants

---

## Data Flow by Module Type

### Navigation module (full Clean Architecture)

```
NavigationScreen (View)
    ↓ dispatches events
NavigationBloc
    ↓ calls UseCases
StartNavigationUseCase / UpdateNavigationProgressUseCase /
PauseNavigationUseCase / ResumeNavigationUseCase /
EndNavigationUseCase / RecalculateRouteUseCase
    ↓ calls
NavigationRepository ← → Supabase (sesiones_navegacion, progreso_navegacion_tiempo_real)
LocationTrackingService ← → geolocator / Android foreground service
NavigationVoiceService ← → flutter_tts
NavigationTrackingService ← → polyline snap / off-route detection
GoogleDirectionsService ← → Google Directions API (HTTP)
```

### All other modules (BLoC → Repository → Supabase)

```
Screen (View)
    ↓
BLoC
    ↓
Repository (if one exists) OR direct Supabase client call
    ↓
Supabase
```

### MapaCompartidoScreen (StatefulWidget exception)

```
MapaCompartidoScreen (StatefulWidget, local state)
    ↓ direct subscriptions
6 Supabase Realtime StreamSubscriptions
    ↓
ubicaciones_tiempo_real, participantes_sesion,
progreso_navegacion_tiempo_real, rutas_sesion,
sesiones_ruta_activa, connectivity
```

---

## BLoCs

| BLoC | Scope | Dependencies |
|------|-------|-------------|
| AuthBloc | Global (app-level, provided in MaterialApp) | AuthRepository |
| LoginBloc | Per-screen | AuthRepository |
| RoutesBloc | Per-screen | Supabase client directly |
| SavedRoutesBloc | Per-screen | Supabase client directly |
| NavigationBloc | Per-screen | StartNavigationUseCase, UpdateNavigationProgressUseCase, PauseNavigationUseCase, ResumeNavigationUseCase, EndNavigationUseCase, RecalculateRouteUseCase, LocationTrackingService, NavigationVoiceService, NavigationTrackingService |
| EventsBloc | Per-screen | Supabase client directly |
| CommunityBloc | Per-screen | Supabase client directly |
| ProfileBloc | Per-screen | Supabase client directly |
| TalleresBloc | Per-screen | Supabase client directly |
| ThemeCubit | Global (app-level) | SharedPreferences |

**Removed (dead code)**: HomeBloc was never instantiated and has been deleted.

---

## UseCases (Navigation module only)

Located in `lib/domain/usecases/navigation/`:

| UseCase | Purpose |
|---------|---------|
| StartNavigationUseCase | Initializes a navigation session, fetches route from GoogleDirectionsService, persists to Supabase |
| UpdateNavigationProgressUseCase | Updates current step, snapped position, distance; writes to progreso_navegacion_tiempo_real |
| PauseNavigationUseCase | Sets navigation estado to 'paused', pauses location tracking |
| ResumeNavigationUseCase | Resumes from paused state, restarts location tracking |
| EndNavigationUseCase | Completes or cancels navigation, optionally saves to rutas_realizadas |
| RecalculateRouteUseCase | Triggered after off-route detection; calls GoogleDirectionsService for new route from current position |

---

## Repositories

Located in `lib/data/repositories/`:

| Repository | Handles |
|-----------|---------|
| GrupoRepository | Groups, sessions (sesiones_ruta_activa), participants, real-time location upserts, shared routes (rutas_sesion) |
| NavigationRepository | Navigation sessions (sesiones_navegacion), progress tracking (progreso_navegacion_tiempo_real), state streaming |
| EventRepository | Events CRUD, participation management, evento_grupos associations |
| AuthRepository | Sign in, sign up, Google OAuth, sign out, session management |

**Removed (dead code)**: TallerRepository, PostRepository, UserRepository, RouteRepository, RouteApiService, TallerApiService, UserApiService, PostApiService, CacheService, StorageService, ProfileService.

---

## Data Services

### `lib/data/services/`

| Service | Purpose |
|---------|---------|
| GoogleDirectionsService | Makes HTTP calls to Google Directions API; decodes step-level polylines; concatenates step polylines for full route precision |
| AuthApiService | Wraps Supabase auth operations (signIn, signUp, OAuth, signOut) |

### `lib/services/`

| Service | Purpose |
|---------|---------|
| LocationTrackingService | GPS position stream via geolocator; manages Android foreground service via `ForegroundNotificationConfig`; publishes to `geolocator_channel_01` notification channel |
| NavigationVoiceService | Text-to-speech via flutter_tts; triggers announcements at 200m and 50m from next maneuver, and on step change |
| NavigationTrackingService | Snap-to-polyline for GPS precision; off-route detection with 3-second / 50-meter threshold |
| MarkerStateManager | Manages Google Maps marker state for participants in `MapaCompartidoScreen` |
| NotificationService | FCM token registration; stores token in `fcm_tokens` table; handles incoming FCM messages |

---

## Screens

```
lib/presentation/views/
├── auth/
│   ├── splash_screen.dart
│   ├── login_screen.dart
│   ├── register_screen.dart
│   └── reset_password_screen.dart
├── home/
│   └── home_screen.dart          ← bottom navigation, 5 modules
├── profile/
│   ├── profile_screen.dart
│   └── edit_profile_screen.dart
├── events/
│   ├── events_screen.dart
│   ├── event_detail_screen.dart
│   └── create_event_screen.dart
├── routes/
│   ├── rutas_screen.dart
│   ├── saved_routes_screen.dart
│   ├── create_route_screen.dart
│   ├── route_detail_screen.dart
│   └── map_picker_screen.dart
├── talleres/
│   ├── talleres_screen.dart
│   └── taller_detail_screen.dart
├── community/
│   ├── community_screen.dart
│   ├── create_post_screen.dart
│   └── post_detail_screen.dart
├── grupos/
│   ├── grupos_screen.dart
│   ├── detalle_grupo_screen.dart
│   ├── crear_grupo_screen.dart
│   ├── editar_grupo_screen.dart
│   ├── unirse_grupo_screen.dart
│   └── mapa_compartido_screen.dart   ← StatefulWidget, local state
└── navigation/
    └── navigation_screen.dart        ← wraps NavigationBloc + all dependencies
```

---

## Key Package Versions

| Package | Version | Purpose |
|---------|---------|---------|
| flutter_bloc | ^8.1.3 | BLoC state management |
| equatable | ^2.0.5 | Value equality for BLoC events/states |
| supabase_flutter | ^2.9.0 | Supabase client + Realtime + Auth |
| google_maps_flutter | ^2.12.0 | Maps rendering |
| geolocator | ^11.0.0 | GPS + Android foreground service |
| permission_handler | ^11.0.0 | Runtime permissions |
| flutter_tts | ^4.2.0 | Text-to-speech for voice guidance |
| firebase_messaging | ^15.2.5 | FCM push notifications |
| flutter_local_notifications | ^18.0.1 | Local notification display |
| http | ^0.13.6 | Google Directions API HTTP calls |
| shared_preferences | ^2.2.2 | Theme persistence |
| app_links | ^6.4.0 | Deep links |
| package_info_plus | ^8.0.0 | App version display |
