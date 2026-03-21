# Deployment — MotoConnect

**Current Version**: 1.2.1+1
**Current Branch**: MotoConnect_1.2.0
**Platform**: Android only (iOS, web, Linux, macOS, Windows have been removed from the project)

---

## Android Build

### Debug

```bash
flutter build apk --debug
```

Output: `build/app/outputs/flutter-apk/app-debug.apk`

### Release (APK)

```bash
flutter build apk --release
```

Output: `build/app/outputs/flutter-apk/app-release.apk`

### Release (App Bundle — for Play Store)

```bash
flutter build appbundle --release
```

Output: `build/app/outputs/bundle/release/app-release.aab`

### Run on Connected Device

```bash
flutter run --release
```

---

## Build Configuration

**Build file**: `android/app/build.gradle.kts` (Kotlin DSL)

**Min SDK**: Check `build.gradle.kts` for `minSdk` value.
**Target SDK**: Check `build.gradle.kts` for `targetSdk` value.

**Version name and code** are set in `pubspec.yaml`:

```yaml
version: 1.2.1+1
# 1.2.1 = versionName (displayed to users)
# 1    = versionCode (integer, must increment on each Play Store upload)
```

To bump version for a new release, update this line in `pubspec.yaml`.

---

## Signing

A release build requires a keystore. Configure signing in `android/app/build.gradle.kts` using a `signingConfigs` block. Store keystore credentials outside the repository (environment variables or a `key.properties` file excluded via `.gitignore`).

---

## Pre-Release Checklist

- [ ] Update `version` in `pubspec.yaml` (increment versionCode for Play Store)
- [ ] Confirm `SUPABASE_URL` and `SUPABASE_ANON_KEY` point to production project (`otxzwutudsruildrtuzy`)
- [ ] Confirm `GOOGLE_MAPS_API_KEY` is set in `android/app/src/main/AndroidManifest.xml`
- [ ] Confirm `google-services.json` for Firebase is present in `android/app/`
- [ ] Run `flutter pub get` to ensure dependencies are up to date
- [ ] Run `flutter analyze` — fix all warnings and errors
- [ ] Test on a physical Android device (emulators do not reliably test GPS or foreground services)
- [ ] Verify notification channels appear correctly:
  - `geolocator_channel_01` (IMPORTANCE_LOW) — location tracking foreground notification
  - `eventos_channel` (IMPORTANCE_HIGH) — event push notifications
  - `sesiones_channel` (IMPORTANCE_HIGH) — session and SOS push notifications
- [ ] Test background GPS tracking (minimize app while in `MapaCompartidoScreen`)
- [ ] Test FCM push notifications (create event, start session)
- [ ] Verify Supabase Realtime connections in `MapaCompartidoScreen` (participant updates, location updates)
- [ ] Verify turn-by-turn navigation voice guidance
- [ ] Verify off-route detection and recalculation

---

## Edge Function Deployment

Edge Functions are deployed via the Supabase CLI.

### Install / Update CLI

```bash
npm install -g supabase
```

### Login

```bash
supabase login
```

### Deploy a Single Function

```bash
supabase functions deploy send-session-notification --project-ref otxzwutudsruildrtuzy
supabase functions deploy send-event-notification --project-ref otxzwutudsruildrtuzy
supabase functions deploy send-event-reminders --project-ref otxzwutudsruildrtuzy
```

### Deploy All Functions

```bash
supabase functions deploy --project-ref otxzwutudsruildrtuzy
```

### Edge Function Environment Secrets

Edge Functions require Firebase service account credentials for FCM. Set these as Supabase secrets:

```bash
supabase secrets set FIREBASE_SERVICE_ACCOUNT='{"type":"service_account",...}' --project-ref otxzwutudsruildrtuzy
```

Secrets are accessible inside edge functions via `Deno.env.get('FIREBASE_SERVICE_ACCOUNT')`.

---

## Database Migrations

Migrations are tracked in `supabase/migrations/`. Apply pending migrations:

```bash
supabase db push --project-ref otxzwutudsruildrtuzy
```

To create a new migration file:

```bash
supabase migration new <migration_name>
```

This creates a timestamped SQL file in `supabase/migrations/`. Write the migration SQL, then push.

---

## Environment Variables

The app reads Supabase and Google Maps configuration at build time. These values are typically set in:
- `lib/core/config/` or directly in `main.dart`
- `android/app/src/main/AndroidManifest.xml` for the Maps API key

Do not commit API keys to the repository. Use environment-specific configuration or CI/CD secrets.

---

## CI/CD Notes

- Branch `MotoConnect_1.2.0` is the current development branch.
- `main` is the production-stable branch.
- Pull requests should target `main` for releases.
- The iOS, web, Linux, macOS, and Windows platform directories have been removed. Do not restore them unless the platforms are being actively supported.
