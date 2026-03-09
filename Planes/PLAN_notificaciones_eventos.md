# Plan: Sistema de Notificaciones Push para Eventos

## Contexto
MotoConnect necesita notificar a usuarios sobre eventos nuevos y recordatorios previos.
Actualmente NO existe ningún sistema de notificaciones.

**Estado actual de Firebase en el proyecto:**
- `google-services.json` presente pero con `oauth_client: []` vacío
- El Gradle plugin `com.google.gms.google-services` está aplicado (necesario para `google_sign_in`)
- Firebase **NO** se usa para autenticación — Supabase maneja la auth completa
- El `google_sign_in` usa credenciales de Google Cloud Console (Web Client ID) configuradas en Supabase OAuth
- **Ningún SDK de Firebase** (firebase_core, firebase_messaging, etc.) está instalado en Flutter

La solución agrega Firebase Cloud Messaging (FCM) **solo para push notifications**, manteniéndolo como servicio independiente de la auth (que sigue siendo Supabase).

---

## Qué requiere FCM (resumen para el equipo)

| Componente | Qué es | Dónde configurar |
|---|---|---|
| Firebase Console | Habilitar Cloud Messaging API | Firebase Console → proyecto motoconnet-auth |
| Service Account Key | JSON con credenciales del servidor | Firebase → Project Settings → Service Accounts → Generate key |
| Supabase Secret | Almacena el JSON del Service Account | Supabase Dashboard → Settings → Vault |
| Tokens de dispositivo | Generados por FCM en cada dispositivo | Se guardan en tabla `fcm_tokens` en Supabase |
| pg_cron | Ejecuta la tarea diaria de recordatorios | Supabase → Database → Extensions → habilitar pg_cron |

---

## Pre-requisitos manuales (una sola vez)

1. **Firebase Console**: En proyecto `motoconnet-auth` → Build → Cloud Messaging → habilitar API
2. **Service Account**: Project Settings → Service Accounts → "Generate new private key" → descargar JSON
3. **Supabase Secret**: Dashboard → Settings → Vault → crear secret `FIREBASE_SERVICE_ACCOUNT` con el JSON
4. **pg_cron**: Dashboard → Database → Extensions → habilitar `pg_cron`
5. **pg_net**: Dashboard → Database → Extensions → verificar que `pg_net` esté habilitado (normalmente ya lo está)

---

## Arquitectura

```
[Evento creado en DB]
      │
      ▼
[DB Trigger → pg_net]──────►[Edge Function: send-event-notification]
                                        │
                                        ▼
                               [Consulta fcm_tokens]
                                        │
                                        ▼
                               [Firebase HTTP v1 API]
                                        │
                                        ▼
                            [Notificación en todos los dispositivos]

[pg_cron: diario 9AM]──────►[Edge Function: send-event-reminders]
                                        │
                                        ▼
                           [Busca eventos de mañana]
                           [Filtra participantes por estado]
                                        │
                                        ▼
                               [Firebase HTTP v1 API]
                                        │
                                        ▼
                         [Notificación a confirmados y posibles]
```

---

## Fase 1: Backend — Base de datos y Edge Functions

### 1.1 Migración SQL: tabla `fcm_tokens`
**Archivo a crear:** `scripts/create_fcm_tokens_table.sql`

```sql
CREATE TABLE IF NOT EXISTS fcm_tokens (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  usuario_id UUID REFERENCES usuarios(id) ON DELETE CASCADE,
  token TEXT NOT NULL,
  plataforma TEXT DEFAULT 'android',
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(usuario_id, token)
);
-- RLS
ALTER TABLE fcm_tokens ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Users manage own tokens" ON fcm_tokens
  USING (auth.uid()::text = usuario_id::text);
```

### 1.2 Trigger en `eventos` INSERT
**Archivo a crear:** `scripts/setup_event_notification_trigger.sql`

Crea función Postgres que llama via `pg_net.http_post` a la Edge Function
`send-event-notification` cuando se inserta un nuevo evento.

### 1.3 pg_cron para recordatorios diarios
**Archivo a crear:** `scripts/setup_pg_cron_reminders.sql`

Crea un job en pg_cron que ejecuta a las 9:00 AM UTC diariamente y llama
a la Edge Function `send-event-reminders`.

### 1.4 Edge Function: `send-event-notification`
**Archivo a crear:** `supabase/functions/send-event-notification/index.ts`

- Recibe payload del trigger (nuevo evento con id, titulo, grupo_id, organizador_id)
- Consulta `fcm_tokens` para obtener TODOS los tokens registrados
- Consulta `grupos_ruta` para obtener nombre del grupo (si existe)
- Consulta `usuarios` para obtener nombre del creador
- Envía FCM via Firebase Admin SDK HTTP v1:
  - **Título:** `Nuevo Evento`
  - **Cuerpo:** `"{titulo}", a cargo de {nombre_grupo} o {nombre_creador}`
  - **data:** `{ type: "event_created", event_id: "..." }`
  - **icon:** `@mipmap/ic_launcher` (icono de la app)
  - **channel_id:** `eventos_channel`

### 1.5 Edge Function: `send-event-reminders`
**Archivo a crear:** `supabase/functions/send-event-reminders/index.ts`

- Consulta eventos cuya `fecha_hora` sea mañana (entre 00:00 y 23:59 UTC del día siguiente)
- Para cada evento consulta `participantes_eventos` filtrando por `estado`:
  - `confirmado`: Título `Recordatorio`, body `Mañana es el evento "{titulo}", recuerda asistir`
  - `posible`: Título `Confirma tu asistencia`, body `Mañana es el evento "{titulo}", confirma tu asistencia`
- Une con `fcm_tokens` por `usuario_id` para obtener los tokens
- Envía FCM en batch (multicast)
- **channel_id:** `eventos_channel`

---

## Fase 2: Flutter — Dependencias

### 2.1 `pubspec.yaml`
Agregar:
```yaml
firebase_core: ^3.13.0
firebase_messaging: ^15.2.5
flutter_local_notifications: ^18.0.1
```

---

## Fase 3: Flutter — Nuevo servicio

### 3.1 `lib/services/notification_service.dart` ← CREAR
Singleton `NotificationService` con:
- `initialize()`:
  - Inicializa `firebase_messaging` (NO necesita `firebase_core` si google-services.json ya está)
  - Configura `flutter_local_notifications` con canal `eventos_channel`
  - Pide permiso de notificaciones (`requestPermission()`)
  - Obtiene FCM token y lo guarda en Supabase
  - Configura `onTokenRefresh` → actualiza token en Supabase
  - Configura handler de mensajes en foreground → muestra notificación local
  - Configura handler de tap en notificación → navega a detalle del evento
- `_saveTokenToSupabase(token)`: upsert en tabla `fcm_tokens`
- `_handleForegroundMessage(message)`: muestra notificación local con `flutter_local_notifications`
- `_handleNotificationTap(payload)`: navega a `/eventos` o detalle del evento según `event_id`

### 3.2 `lib/data/services/api/notification_api_service.dart` ← CREAR
```dart
class NotificationApiService {
  Future<void> saveToken(String userId, String token) async { ... }
  Future<void> deleteToken(String userId) async { ... }
}
```
Usa `ApiConstants.fcmTokensTable` para las operaciones en Supabase.

---

## Fase 4: Flutter — Archivos existentes a modificar

### 4.1 `pubspec.yaml`
Agregar las dependencias de la Fase 2.

### 4.2 `lib/main.dart`
- Llamar a `NotificationService().initialize()` después de inicializar Supabase
- Configurar `FirebaseMessaging.onBackgroundMessage` handler (función top-level)

### 4.3 `android/app/src/main/kotlin/com/example/motoconnect/MainActivity.kt`
- Agregar canal `eventos_channel` en `crearCanalNotificacionUbicacion()`:
  ```kotlin
  val eventChannel = NotificationChannel(
    "eventos_channel",
    "Eventos MotoConnect",
    NotificationManager.IMPORTANCE_HIGH
  ).apply {
    description = "Notificaciones de nuevos eventos y recordatorios"
    setShowBadge(true)
  }
  manager.createNotificationChannel(eventChannel)
  ```

### 4.4 `lib/core/constants/api_constants.dart`
Agregar:
```dart
static const String fcmTokensTable = 'fcm_tokens';
```

### 4.5 `lib/presentation/blocs/auth/auth/auth_bloc.dart`
- En `_onAuthCheckRequested` y `_onAuthLoginSucceeded`: llamar a
  `NotificationService().refreshToken()` cuando el estado pasa a `authenticated`.
- Esto garantiza que el token FCM siempre esté actualizado en Supabase.

---

## Fase 5: Documentación

### 5.1 `docs/modules/EVENTS.md` ← MODIFICAR
Agregar sección "Sistema de Notificaciones de Eventos":
- Descripción de los 3 tipos de notificación
- Textos de cada notificación
- Flujo de notificación al crear evento
- Flujo de recordatorios por pg_cron

### 5.2 `docs/setup/SUPABASE_SETUP.md` ← MODIFICAR
Agregar sección "Configuración FCM y Notificaciones":
- Pasos para habilitar Firebase Cloud Messaging
- Cómo obtener y configurar el Service Account Key en Supabase Vault
- Cómo habilitar pg_cron
- Cómo desplegar las Edge Functions

### 5.3 `docs/api/SUPABASE_SCHEMA.md` ← MODIFICAR
Agregar tabla `fcm_tokens` al esquema documentado.

---

## Resumen de archivos

| Archivo | Acción |
|---|---|
| `scripts/create_fcm_tokens_table.sql` | CREAR |
| `scripts/setup_event_notification_trigger.sql` | CREAR |
| `scripts/setup_pg_cron_reminders.sql` | CREAR |
| `supabase/functions/send-event-notification/index.ts` | CREAR |
| `supabase/functions/send-event-reminders/index.ts` | CREAR |
| `lib/services/notification_service.dart` | CREAR |
| `lib/data/services/api/notification_api_service.dart` | CREAR |
| `pubspec.yaml` | MODIFICAR (+ dependencias FCM) |
| `lib/main.dart` | MODIFICAR (init NotificationService) |
| `android/app/src/main/kotlin/.../MainActivity.kt` | MODIFICAR (+ canal eventos) |
| `lib/core/constants/api_constants.dart` | MODIFICAR (+ fcmTokensTable) |
| `lib/presentation/blocs/auth/auth/auth_bloc.dart` | MODIFICAR (refresh token en auth) |
| `docs/modules/EVENTS.md` | MODIFICAR |
| `docs/setup/SUPABASE_SETUP.md` | MODIFICAR |
| `docs/api/SUPABASE_SCHEMA.md` | MODIFICAR |

**Nota:** Los use cases de eventos NO necesitan modificarse. La notificación de creación se
dispara desde el DB trigger (100% server-side), no desde el use case de Flutter.

---

## Verificación

1. **Token registration**: Iniciar sesión en la app → verificar fila en tabla `fcm_tokens` en Supabase
2. **Notificación de creación**: Crear un evento → dentro de segundos llega push en otro dispositivo
3. **Notificación foreground**: Con la app abierta, crear evento → debe aparecer la notificación local
4. **Tap en notificación**: Tocar la notificación → debe navegar a la pantalla de eventos
5. **Recordatorio pg_cron**: Crear evento para mañana → registrar participante confirmado y posible → disparar cron manualmente → verificar que lleguen las notificaciones
6. **Canal de notificación**: Android Settings → Notifications → MotoConnect → verificar canal "Eventos MotoConnect"
