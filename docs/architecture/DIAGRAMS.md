# Diagramas — MotoConnect

## Diagrama de Relaciones de la Base de Datos

```
auth.users ──────── usuarios ─────────────────────────────────────────────────┐
                        │                                                      │
          ┌─────────────┼──────────────────┐                                  │
          │             │                  │                                   │
    grupos_ruta    rutas_realizadas   comentarios_comunidad                    │
          │             │                │      │      │                       │
   ┌──────┼──────┐       │         (ruta)│      │(ev.) │(taller)               │
   │      │      │       │               │      │      │                       │
miembros solic. bloq.    │           eventos    │   talleres                   │
_grupo   _grupo eados    │               │      │                              │
                         │          evento_grupos                              │
                         │               │                                    │
                         │        participantes_eventos                        │
                         │                                                    │
                         └───── sesiones_ruta_activa ─────────────────────────┘
                                         │
                          ┌──────────────┼──────────────────┐
                          │              │                   │
                 participantes_sesion  rutas_sesion  ubicaciones_tiempo_real
                          │
                  sesiones_navegacion
                          │
                 progreso_navegacion_tiempo_real
```

---

## Flujo de Autenticación

```
LoginScreen
    │ add(LoginSubmitted)
    ▼
LoginBloc → LoginUseCase → AuthRepository → AuthApiService
    │                                           │
    │                                    supabase.auth.signIn()
    │                                           │
    ▼                                           │
LoginSuccess ──────────────────────────────────┘
    │
    ▼
AuthBloc.add(AuthUserChanged) → AuthAuthenticated
    │
    ▼
Navigator → /home
```

---

## Flujo de Evento Privado (RLS)

```
Usuario consulta eventos
    │
    ▼
eventos_select_policy verifica:
    ├── is_public = true  → visible
    ├── creado_por = auth.uid()  → visible
    └── EXISTS (
          evento_grupos eg
          JOIN miembros_grupo mg ON mg.grupo_id = eg.grupo_id
          WHERE eg.evento_id = eventos.id
          AND mg.usuario_id = auth.uid()
        )  → visible
```

**Nota:** La policy de `evento_grupos` usa la función `is_event_creator()` con `SECURITY DEFINER` para evitar recursión infinita entre las políticas de `eventos` y `evento_grupos`.

---

## Flujo de Notificaciones Push

```
Usuario crea evento
    │
    ▼
INSERT en tabla `eventos`
    │
    ▼
Trigger: trigger_notify_new_event
    │
    ▼
notify_new_event() — función PL/pgSQL
    │ HTTP POST via pg_net
    ▼
Edge Function: send-event-notification
    │
    ├── Consulta fcm_tokens de destinatarios
    ├── Llama Firebase Cloud Messaging API
    │
    └── Notificación push llega al dispositivo
          │
          ▼
    App en background: _firebaseBackgroundMessageHandler (main.dart)
    App en foreground: NotificationService.instance
```

---

## Flujo de Sesión en Vivo (Mapa Compartido)

```
Líder crea sesión
    │
    ▼
INSERT sesiones_ruta_activa
    │ (trigger_aprobar_creador)
    ▼
INSERT participantes_sesion (estado=aprobado)
    │
    ▼
MapaCompartidoScreen suscribe a Supabase Realtime:
    ├── ubicaciones_tiempo_real → actualiza marcadores en mapa
    ├── participantes_sesion → muestra lista de participantes
    └── rutas_sesion → muestra destino compartido

LocationTrackingService (foreground service)
    │ cada N segundos
    ▼
UPSERT ubicaciones_tiempo_real
    │
    ▼
Supabase Realtime broadcast a todos los participantes
```
