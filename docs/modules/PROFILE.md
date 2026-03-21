# Profile Module

**Screens**: `lib/presentation/views/profile/profile_screen.dart`, `lib/presentation/views/profile/edit_profile_screen.dart`
**BLoC**: `ProfileBloc`
**Storage**: `avatars` bucket (Supabase Storage)
**Table**: `usuarios`

---

## UserModel

**Location**: `lib/data/models/user_model.dart`

The UserModel maps directly to the `usuarios` table. The `color_mapa` field that existed in earlier versions was removed in migration `remove_color_mapa` (2026-03-15) and is not present in the model or table.

| Field | Type | Source Column | Purpose |
|-------|------|--------------|---------|
| id | String | usuarios.id | User UUID, matches auth.users.id |
| email | String | usuarios.correo | User email address |
| nombre | String? | usuarios.nombre | Full name |
| apodo | String? | usuarios.apodo | Display nickname |
| modeloMoto | String? | usuarios.modelo_moto | Motorcycle model |
| fotoPerfilUrl | String? | usuarios.foto_perfil_url | Profile photo URL (avatars bucket) |

Model uses const constructor, `fromJson`, `toJson`, and `copyWith`.

---

## ProfileBloc

Manages loading and updating the user profile.

### Events

| Event | Purpose |
|-------|---------|
| LoadProfile | Fetches the current user's `usuarios` record from Supabase |
| UpdateProfile | Updates nombre, apodo, modeloMoto fields |
| UpdateProfilePhoto | Uploads a new photo to the `avatars` bucket and updates `foto_perfil_url` |

### States

| State | Meaning |
|-------|---------|
| ProfileInitial | No load started |
| ProfileLoading | Fetch or update in progress |
| ProfileLoaded | Profile data available, carries `UserModel` |
| ProfileUpdated | Update successfully saved |
| ProfileError | Error with message |

---

## Photo Upload Flow

1. User selects image via `image_picker` (gallery or camera).
2. `UpdateProfilePhoto` event dispatched to `ProfileBloc`.
3. Image uploaded to `avatars` bucket with path `{userId}/avatar.jpg` (overwrites previous).
4. Public URL retrieved from Supabase Storage.
5. `usuarios.foto_perfil_url` updated with new URL.
6. `ProfileLoaded` state emitted with updated `UserModel`.

The `avatars` bucket is configured with public read access — no signed URLs required for display.

---

## App Version Display

`profile_screen.dart` uses `package_info_plus` to read and display the current app version (e.g., `1.2.1`). This is shown in the profile screen UI as a static informational label. The version comes from `pubspec.yaml` (`version: 1.2.1+1`).

---

## RLS

The `usuarios` table has the following policies relevant to profile editing:

| Operation | Condition |
|-----------|-----------|
| SELECT | `true` — any authenticated user can read any profile |
| UPDATE | `id = auth.uid()` — users can only update their own record |

Users cannot modify another user's profile. The Supabase client enforces this via RLS; no application-level guard is required for the basic case.

---

## Profile Screen Features

- Displays: avatar photo, nombre, apodo, modeloMoto.
- Shows app version (from `package_info_plus`).
- Navigates to `edit_profile_screen.dart` for editing.
- Provides access to theme toggle (light/dark) via ThemeCubit.

## Edit Profile Screen Features

- Editable fields: nombre, apodo, modeloMoto.
- Photo selection and upload.
- Save dispatches `UpdateProfile` or `UpdateProfilePhoto` events to `ProfileBloc`.
