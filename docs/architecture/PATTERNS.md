# Design Patterns — MotoConnect

This document describes the design patterns actually used in the codebase as of version 1.2.1+1.

---

## 1. BLoC Pattern

All state management uses `flutter_bloc`. BLoCs follow the `Event → BLoC → State` structure. States and events extend `Equatable` for value comparison.

### Global vs Per-Screen BLoCs

| BLoC | Scope | Provided at |
|------|-------|-------------|
| AuthBloc | Global | `MaterialApp` root via `BlocProvider` |
| ThemeCubit | Global | `MaterialApp` root via `BlocProvider` |
| All other BLoCs | Per-screen | `BlocProvider` in the individual screen's widget tree or route |

Global BLoCs are instantiated once for the app's lifetime. Per-screen BLoCs are created when the screen is pushed and disposed when it is popped.

### BLoC Access Pattern

Screens retrieve global BLoCs via `context.read<AuthBloc>()` or `context.watch<AuthBloc>()`. Per-screen BLoCs are consumed locally.

---

## 2. Clean Architecture — Partial Implementation

Clean Architecture is fully implemented **only for the Navigation module**:

```
View → BLoC → UseCase → Repository → Supabase / Service
```

For all other modules, the UseCase layer was removed during dead code cleanup:

```
View → BLoC → Repository (if one exists) OR direct Supabase client → Supabase
```

Modules without repositories (RoutesBloc, EventsBloc, CommunityBloc, ProfileBloc, TalleresBloc) call `Supabase.instance.client` directly from within the BLoC.

This inconsistency is intentional — the removed layers had no logic and were pure pass-throughs.

---

## 3. Immutable Models

All data models use:
- `const` constructors where possible
- `fromJson(Map<String, dynamic>)` factory constructor
- `toJson()` method returning `Map<String, dynamic>`
- `copyWith(...)` method for producing modified copies

Models are not mutable — BLoC states carry new model instances rather than modifying existing ones.

---

## 4. Supabase Realtime — StatefulWidget Pattern

Supabase Realtime subscriptions are **not used inside BLoCs**. The only real-time UI in the app is `MapaCompartidoScreen`, which is a `StatefulWidget`.

### Why StatefulWidget for Real-Time

BLoCs do not own stream lifecycles well for Supabase Realtime channels because:
- Realtime channels must be unsubscribed when the widget is disposed.
- `StatefulWidget.dispose()` provides a clean lifecycle hook for cancelling 6 simultaneous subscriptions.
- The real-time data is tightly coupled to map marker state managed by `MarkerStateManager`, which is also local to the widget.

### Subscription Management

All 6 `StreamSubscription` objects are stored as fields on the `_MapaCompartidoScreenState` class and cancelled in `dispose()`:

```
_participantesSubscription?.cancel();
_ubicacionesSubscription?.cancel();
_navigationProgressSubscription?.cancel();
_rutaCompartidaSubscription?.cancel();
_estadoSesionSubscription?.cancel();
_conectadoSubscription?.cancel();
```

---

## 5. Android Foreground Service Pattern for Background GPS

GPS tracking must continue when the app is in the background. This is handled via geolocator's foreground service support on Android.

### Setup in LocationTrackingService

```dart
// ForegroundNotificationConfig passed to geolocator's getPositionStream
ForegroundNotificationConfig(
  notificationChannelName: 'geolocator_channel_01',
  notificationTitle: 'MotoConnect',
  notificationText: 'Tracking your location...',
  enableWakeLock: true,
)
```

### Notification Channel Pre-Creation Pattern

geolocator creates `geolocator_channel_01` with `IMPORTANCE_NONE` if it does not already exist, making the foreground service notification invisible and potentially causing issues on some devices.

**Fix**: `MainActivity.kt` pre-creates all three notification channels **before** any Flutter plugin can create them, using the correct importance levels:

```kotlin
// MainActivity.kt — channel creation in configureFlutterEngine()
createNotificationChannel(
    "geolocator_channel_01",
    "Location Tracking",
    NotificationManager.IMPORTANCE_LOW   // was IMPORTANCE_NONE without this fix
)
createNotificationChannel(
    "eventos_channel",
    "Eventos",
    NotificationManager.IMPORTANCE_HIGH
)
createNotificationChannel(
    "sesiones_channel",
    "Sesiones y SOS",
    NotificationManager.IMPORTANCE_HIGH
)
```

If geolocator tries to create `geolocator_channel_01` after this, Android ignores the call because the channel already exists with its configured importance.

---

## 6. Permission Handling — Import Conflict Resolution

Both `permission_handler` and `geolocator` export a `ServiceStatus` enum. This causes a compile error when both are imported in the same file.

**Pattern used**: `hide ServiceStatus` on the `permission_handler` import:

```dart
import 'package:permission_handler/permission_handler.dart' hide ServiceStatus;
import 'package:geolocator/geolocator.dart'; // ServiceStatus comes from here
```

This is applied consistently in files that use both packages.

---

## 7. Repository Pattern

Repositories encapsulate all Supabase query logic for a domain entity. They return typed model objects and throw typed exceptions rather than exposing raw Supabase responses.

The 4 repositories that exist:
- `GrupoRepository` — groups, sessions, participants, real-time location upserts, shared routes
- `NavigationRepository` — navigation sessions, progress
- `EventRepository` — events, participation
- `AuthRepository` — sign in, sign up, Google OAuth, sign out

BLoCs that bypass repositories (RoutesBloc, EventsBloc, CommunityBloc, ProfileBloc, TalleresBloc) call `Supabase.instance.client` directly.

---

## 8. Theme Pattern (ThemeCubit)

Theme preference is persisted with SharedPreferences. ThemeCubit is global (provided at app root).

- `ThemeCubit.toggleTheme()` switches between light and dark.
- `AppTheme.lightTheme` and `AppTheme.darkTheme` are defined in `lib/core/theme/app_theme.dart`.
- The theme selector UI is in `profile_screen.dart`.
- On app launch, `ThemeCubit` reads the saved preference from SharedPreferences.

---

## 9. Deep Links (app_links)

The `app_links` package handles incoming deep links (e.g., group invitation links). The link is received in `main.dart` and routed to the appropriate screen.

---

## 10. What Was Removed (Not Patterns to Use)

The following patterns existed in earlier versions and were removed in the MotoConnect_1.2.0 branch cleanup. Do not reintroduce them:

| Removed | Reason |
|---------|--------|
| HomeBloc | Never instantiated — dead code |
| UseCase layer for Auth, Routes, Community, Talleres, Events | Pure pass-throughs with no logic |
| TallerRepository, PostRepository, UserRepository, RouteRepository | BLoCs bypassed them entirely |
| RouteApiService, TallerApiService, UserApiService, PostApiService | Unused |
| CacheService, StorageService, ProfileService | Unused |
| GoogleRoadsService | Replaced by GoogleDirectionsService step polylines |
| ErrorHandler, Validators, AppConstants utilities | Unused |
| lib/utils/map_colors.dart | color_mapa feature removed |
