# Despliegue — MotoConnect

## Build Android

### Debug
```bash
flutter build apk --debug
# Output: build/app/outputs/flutter-apk/app-debug.apk
```

### Release (sin firma)
```bash
flutter build apk --release
# Output: build/app/outputs/flutter-apk/app-release.apk
```

### App Bundle (para Play Store)
```bash
flutter build appbundle --release
# Output: build/app/outputs/bundle/release/app-release.aab
```

---

## Configuración de Firma (Android)

Para generar el keystore de release:

```bash
keytool -genkey -v -keystore ~/motoconnect-key.jks \
  -keyalg RSA -keysize 2048 -validity 10000 \
  -alias motoconnect
```

Crear `android/key.properties`:
```properties
storePassword=TU_PASSWORD
keyPassword=TU_KEY_PASSWORD
keyAlias=motoconnect
storeFile=/ruta/a/motoconnect-key.jks
```

---

## Versión de la App

La versión se configura en `pubspec.yaml`:
```yaml
version: 1.1.1+1
#        ^^^^^  versionName (Android versionName)
#               ^ versionCode (Android versionCode)
```

Rama actual: `MotoConnect_1.1.1`

---

## Verificación antes de Release

```bash
# 1. Análisis estático — debe ser 0 errores, 0 warnings
flutter analyze

# 2. Compilación limpia
flutter clean && flutter pub get && flutter build apk --release

# 3. Verificar que firebase, google-services.json y credenciales son de producción
```

---

## Variables a Revisar antes de Release

| Archivo | Campo | Estado actual |
|---------|-------|---------------|
| `api_constants.dart` | `supabaseUrl` | Producción (otxzwutudsruildrtuzy) |
| `api_constants.dart` | `googleMapsApiKey` | Producción |
| `android/app/google-services.json` | `project_id` | Verificar |
| `android/app/build.gradle.kts` | `applicationId` | `com.example.motoconnect` |

---

## Supabase Edge Functions

Desplegar/actualizar Edge Functions con Supabase CLI:

```bash
supabase login
supabase link --project-ref otxzwutudsruildrtuzy

supabase functions deploy send-event-notification
supabase functions deploy send-event-reminders
```
