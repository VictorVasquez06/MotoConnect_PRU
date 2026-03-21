# MotoConnect — Documentation

Flutter application for motorcyclists. Organizes group rides in real time, records routes, discovers events and workshops, and provides community features.

**Version**: 1.2.1 (build 1)
**Flutter**: 3.35.3 / Dart SDK ^3.7.0
**Platform**: Android only
**Backend**: Supabase (project: otxzwutudsruildrtuzy, us-east-2)
**State Management**: flutter_bloc
**Maps**: google_maps_flutter + Google Directions API

---

## Architecture Notes

- **Clean Architecture is partial** — only the Navigation module has a UseCase layer. All other modules go from BLoC directly to a repository or to Supabase.
- `MapaCompartidoScreen` is a `StatefulWidget` with local state — not BLoC-driven — due to 6 simultaneous Supabase Realtime subscriptions.
- iOS, web, Linux, macOS, and Windows platform directories were removed. Android is the only supported target.

---

## Modules

| Module | Screens | BLoC | Notes |
|--------|---------|------|-------|
| Auth | splash, login, register, reset_password | AuthBloc (global), LoginBloc | Google OAuth supported |
| Home | home_screen | — | Bottom nav, 5 tabs |
| Profile | profile_screen, edit_profile_screen | ProfileBloc | Photo upload, version display, theme toggle |
| Events | events_screen, event_detail_screen, create_event_screen | EventsBloc | FCM notifications on creation |
| Routes | rutas_screen, saved_routes_screen, create_route_screen, route_detail_screen, map_picker_screen | RoutesBloc, SavedRoutesBloc | — |
| Talleres | talleres_screen, taller_detail_screen | TalleresBloc | Haversine proximity search |
| Community | community_screen, create_post_screen, post_detail_screen | CommunityBloc | Social feed posts |
| Groups | grupos_screen, detalle_grupo_screen, crear_grupo_screen, editar_grupo_screen, unirse_grupo_screen, mapa_compartido_screen | GruposBloc (list/detail) + local state (mapa) | Real-time GPS, sessions, shared routes |
| Navigation | navigation_screen | NavigationBloc | Turn-by-turn, voice, full UseCase layer |
| Theme | (in profile) | ThemeCubit (global) | Light/dark, SharedPreferences |

---

## Documentation Index

### Architecture

| File | Contents |
|------|---------|
| [architecture/ARCHITECTURE.md](architecture/ARCHITECTURE.md) | Layer structure, BLoC list, repository list, service list, data flow diagrams |
| [architecture/PATTERNS.md](architecture/PATTERNS.md) | BLoC pattern, partial Clean Architecture, Realtime StatefulWidget, foreground service, notification channel pre-creation |
| [architecture/DIAGRAMS.md](architecture/DIAGRAMS.md) | Architecture diagrams |
| [architecture/AUTH.md](architecture/AUTH.md) | Authentication flows |

### Modules

| File | Contents |
|------|---------|
| [modules/GRUPOS.md](modules/GRUPOS.md) | Group lifecycle, session lifecycle, MapaCompartidoScreen internals, connection states, role system |
| [modules/NAVIGATION.md](modules/NAVIGATION.md) | NavigationBloc, UseCases, GoogleDirectionsService step polylines, off-route detection, voice guidance |
| [modules/PROFILE.md](modules/PROFILE.md) | UserModel fields (no color_mapa), photo upload, version display, ProfileBloc |
| [modules/EVENTS.md](modules/EVENTS.md) | Events module |
| [modules/ROUTES.md](modules/ROUTES.md) | Routes module |
| [modules/COMMUNITY.md](modules/COMMUNITY.md) | Community/feed module |
| [modules/TALLERES.md](modules/TALLERES.md) | Talleres module |

### Database

| File | Contents |
|------|---------|
| [database/DATABASE_REPORT.md](database/DATABASE_REPORT.md) | Complete: all 18 tables, RLS policies, 20 triggers, all functions, 4 views, 3 edge functions, 23 migrations |

### API / Schema

| File | Contents |
|------|---------|
| [api/SUPABASE_SCHEMA.md](api/SUPABASE_SCHEMA.md) | Quick-reference: all tables with fields, views, triggers, functions, storage buckets, migrations list |
| [api/ENDPOINTS.md](api/ENDPOINTS.md) | API endpoints reference |
| [api/GOOGLE_APIS.md](api/GOOGLE_APIS.md) | Google Directions API usage |

### Development

| File | Contents |
|------|---------|
| [development/DEPLOYMENT.md](development/DEPLOYMENT.md) | Android build commands (only), pre-release checklist, Edge Function deployment, migration workflow |
| [development/CODING_STANDARDS.md](development/CODING_STANDARDS.md) | Coding standards |
| [development/TESTING.md](development/TESTING.md) | Testing guide |

### Setup & Contributing

| File | Contents |
|------|---------|
| [setup/](setup/) | Environment setup |
| [CONTRIBUTING.md](CONTRIBUTING.md) | Contribution guidelines |

---

## Key Technical Facts

- **Database**: 18 tables, 4 views, 20 triggers, 23 applied migrations
- **Realtime**: Supabase Realtime used in `MapaCompartidoScreen` only (6 subscriptions)
- **Push Notifications**: Firebase FCM via Supabase Edge Functions. 3 notification channels pre-created in `MainActivity.kt`
- **GPS**: geolocator 11.x with Android foreground service. Channel `geolocator_channel_01` pre-created as IMPORTANCE_LOW to override geolocator's default IMPORTANCE_NONE
- **Navigation**: Step-level polylines from Google Directions API concatenated for precision. Off-route: 3 seconds / 50 meters threshold
- **Known RLS gaps**: `grupos_ruta` UPDATE policy is `true` (any authenticated user can update any group); `miembros_grupo` all policies are `true`
