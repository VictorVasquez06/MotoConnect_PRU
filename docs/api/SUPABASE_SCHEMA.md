# Esquema de Base de Datos — Supabase

> El informe completo con descripción detallada de cada tabla, triggers, funciones y seguridad RLS está en [`Planes/InformeBD.md`](../../Planes/InformeBD.md).
> Este archivo es la referencia rápida para desarrollo.

**Proyecto Supabase:** `otxzwutudsruildrtuzy` (MotoConnect — activo)

---

## Resumen de Tablas

| Tabla | Módulo | Descripción |
|-------|--------|-------------|
| `usuarios` | Auth | Perfiles de usuarios (extensión de `auth.users`) |
| `grupos_ruta` | Grupos | Grupos de motociclistas |
| `miembros_grupo` | Grupos | Membresía usuario-grupo |
| `solicitudes_grupo` | Grupos | Solicitudes de ingreso pendientes |
| `usuarios_bloqueados_grupo` | Grupos | Lista negra por grupo |
| `eventos` | Eventos | Eventos y rodadas organizadas |
| `evento_grupos` | Eventos | Relación evento ↔ grupos (many-to-many) |
| `participantes_eventos` | Eventos | Inscritos a eventos con estado |
| `talleres` | Talleres | Directorio de talleres mecánicos |
| `rutas_realizadas` | Rutas | Rutas grabadas/planificadas |
| `sesiones_ruta_activa` | Grupos/Rutas | Rodadas grupales en curso |
| `participantes_sesion` | Grupos/Rutas | Participantes de una sesión activa |
| `rutas_sesion` | Grupos/Rutas | Destino compartido de una sesión |
| `ubicaciones_tiempo_real` | Grupos/Rutas | GPS en vivo de cada participante |
| `sesiones_navegacion` | Navegación | Sesión turn-by-turn de un usuario |
| `progreso_navegacion_tiempo_real` | Navegación | Progreso instantáneo de navegación |
| `comentarios_comunidad` | Comunidad | Feed de posts (nombre histórico) |
| `fcm_tokens` | Notificaciones | Tokens Firebase Cloud Messaging |

---

## Campos Clave por Tabla

### `usuarios`
```
id uuid PK (= auth.users.id)
correo text NOT NULL
nombre text NOT NULL
apodo text
modelo_moto text
foto_perfil_url text
color_mapa integer DEFAULT 0
created_at / updated_at timestamptz
```

### `grupos_ruta`
```
id uuid PK
nombre text NOT NULL
descripcion text
codigo_invitacion text UNIQUE (6 chars, sin I/O/0/1)
creado_por uuid FK→usuarios
foto_url text
activo boolean
created_at / updated_at timestamptz
```

### `miembros_grupo`
```
id uuid PK
grupo_id uuid FK→grupos_ruta
usuario_id uuid FK→usuarios
es_admin boolean
fecha_union timestamptz
UNIQUE(grupo_id, usuario_id)
```

### `solicitudes_grupo`
```
id uuid PK
grupo_id uuid FK→grupos_ruta
usuario_id uuid FK→usuarios
estado text  -- 'pendiente' | 'aprobada' | 'rechazada'
fecha_solicitud timestamptz
fecha_resolucion timestamptz
resuelto_por uuid FK→usuarios
fue_bloqueado_antes boolean
```

### `usuarios_bloqueados_grupo`
```
id uuid PK
grupo_id uuid FK→grupos_ruta
usuario_id uuid FK→usuarios
bloqueado_por uuid FK→usuarios
motivo text
fecha_bloqueo timestamptz
```

### `eventos`
```
id uuid PK
titulo text NOT NULL
descripcion text
fecha_hora timestamptz NOT NULL
creado_por uuid FK→usuarios
is_public boolean
punto_encuentro text
punto_encuentro_lat / _lng float
destino text
destino_lat / destino_lng float
foto_url text
max_participants integer
participants_count integer  -- mantenido por trigger
requires_approval boolean
estado text  -- 'activo' | 'cancelado' | 'finalizado'
reminder_24h_sent boolean
reminder_2h_sent boolean
created_at / updated_at timestamptz
```

### `evento_grupos`
```
evento_id uuid FK→eventos
grupo_id uuid FK→grupos_ruta
PRIMARY KEY (evento_id, grupo_id)
```
> Reemplaza el antiguo campo `grupo_id` directo en `eventos`. Permite asociar un evento a múltiples grupos.

### `participantes_eventos`
```
id uuid PK
evento_id uuid FK→eventos
usuario_id uuid FK→usuarios
estado text  -- 'confirmado' | 'posible' | 'no_asiste'
fecha_registro timestamptz
UNIQUE(evento_id, usuario_id)
```

### `talleres`
```
id uuid PK
nombre text NOT NULL
direccion text
telefono text
horario text
latitud / longitud numeric
ubicacion geography  -- generada automáticamente por trigger (PostGIS)
creado_por uuid FK→usuarios
created_at timestamptz
```

### `rutas_realizadas`
```
id uuid PK
usuario_id uuid FK→usuarios
nombre_ruta text NOT NULL
descripcion_ruta text
puntos jsonb NOT NULL  -- [{lat, lng}, ...]
distancia_km numeric
duracion_minutos integer
imagen_url text
punto_inicio / punto_fin text
tipo_via text
valor_paisajistico integer (1-5)
puntos_interes jsonb
estado text  -- 'activa' | 'archivada' | 'borrador'
created_at / updated_at timestamptz
```

### `sesiones_ruta_activa`
```
id uuid PK
grupo_id uuid FK→grupos_ruta
ruta_id uuid FK→rutas_realizadas (nullable)
nombre_sesion text NOT NULL
descripcion text
iniciada_por uuid FK→usuarios
estado text  -- 'activa' | 'finalizada' | 'pausada'
fecha_inicio / fecha_fin timestamptz
created_at / updated_at timestamptz
```

### `participantes_sesion`
```
id uuid PK
sesion_id uuid FK→sesiones_ruta_activa
usuario_id uuid FK→usuarios
estado_aprobacion text  -- 'pendiente' | 'aprobado' | 'rechazado'
tracking_activo boolean
fecha_solicitud / fecha_aprobacion timestamptz
aprobado_por uuid FK→usuarios
```

### `rutas_sesion`
```
id uuid PK
sesion_id uuid FK→sesiones_ruta_activa
destino_lat / destino_lng float NOT NULL
destino_nombre text
compartida_por uuid FK→usuarios
fecha_compartida timestamptz
```

### `ubicaciones_tiempo_real`
```
id uuid PK
sesion_id uuid FK→sesiones_ruta_activa
usuario_id uuid FK→usuarios
latitud / longitud numeric NOT NULL
velocidad numeric
direccion numeric  -- heading 0-360°
altitud numeric
precision_metros numeric
ultima_actualizacion timestamptz
```

### `sesiones_navegacion`
```
id uuid PK
usuario_id uuid FK→usuarios
sesion_grupal_id uuid FK→sesiones_ruta_activa
origen_lat/lng float NOT NULL
destino_lat/lng float NOT NULL
destino_nombre text
steps jsonb NOT NULL
polyline jsonb NOT NULL
distancia_total_metros float NOT NULL
duracion_total_segundos integer NOT NULL
estado text  -- 'planning' | 'active' | 'completed' | 'cancelled'
paso_actual integer
distancia_recorrida_metros float
fecha_inicio / fecha_fin timestamptz
created_at / updated_at timestamptz
```

### `progreso_navegacion_tiempo_real`
```
id uuid PK
sesion_navegacion_id uuid FK→sesiones_navegacion
usuario_id uuid FK→usuarios
paso_actual integer NOT NULL
ubicacion_lat / ubicacion_lng float NOT NULL
distancia_siguiente_paso float
eta_segundos integer
distancia_restante_metros float
ultima_actualizacion timestamptz
```

### `comentarios_comunidad`
```
id uuid PK
usuario_id uuid FK→usuarios
contenido text
titulo text
tipo text NOT NULL  -- 'texto' | 'imagen' | 'video' | 'ruta_compartida' | 'evento_compartido' | 'taller_compartido'
media_url text  -- imagen o video (Storage)
imagen_url text  -- campo histórico
categoria text
referencia_ruta_id uuid FK→rutas_realizadas
referencia_evento_id uuid FK→eventos
referencia_taller_id uuid FK→talleres
likes_count integer
comentarios_count integer
fecha timestamptz
created_at / updated_at timestamptz
```

### `fcm_tokens`
```
id uuid PK
usuario_id uuid FK→usuarios
token text NOT NULL UNIQUE
plataforma text  -- 'android' | 'ios' | 'web'
created_at / updated_at timestamptz
```

---

## Funciones SQL de Utilidad

| Función | Descripción |
|---------|-------------|
| `handle_new_user()` | Crea fila en `usuarios` al registrarse (trigger en `auth.users`) |
| `generar_codigo_invitacion()` | Código 6-chars sin I/O/0/1 para grupos |
| `buscar_talleres_cercanos(lat, lng, radio_metros)` | Búsqueda geoespacial con PostGIS `ST_DWithin` |
| `is_event_creator(evento_id)` | Verifica si `auth.uid()` creó el evento — `SECURITY DEFINER` para evitar recursión RLS |
| `is_grupo_admin(user_id, grupo_id)` | Verifica si un usuario es admin del grupo |
| `is_grupo_member(user_id, grupo_id)` | Verifica si un usuario es miembro del grupo |
| `get_user_grupo_ids(user_id)` | Retorna todos los grupo_id del usuario |
| `obtener_conteo_participantes(evento_id)` | Conteo desglosado: confirmados / posibles / no_asisten |
| `actualizar_participants_count()` | Trigger: mantiene `eventos.participants_count` |
| `actualizar_ubicacion_taller()` | Trigger: genera columna `ubicacion` geography |

---

## Triggers

| Trigger | Tabla | Evento | Acción |
|---------|-------|--------|--------|
| `on_auth_user_created` | `auth.users` | AFTER INSERT | Crea fila en `usuarios` |
| `trigger_agregar_creador_admin` | `grupos_ruta` | AFTER INSERT | Agrega creador como admin en `miembros_grupo` |
| `trigger_aprobar_creador` | `sesiones_ruta_activa` | AFTER INSERT | Agrega líder como participante aprobado |
| `trigger_participants_count` | `participantes_eventos` | AFTER INSERT/UPDATE/DELETE | Actualiza `eventos.participants_count` |
| `trigger_notify_new_event` | `eventos` | AFTER INSERT | Llama Edge Function de notificación |
| `trigger_session_started` | `sesiones_ruta_activa` | AFTER INSERT | Notifica inicio de rodada al grupo |
| `trigger_session_ended` | `sesiones_ruta_activa` | AFTER UPDATE (estado→finalizada) | Notifica fin de rodada |
| `trigger_member_joined` | `participantes_sesion` | AFTER UPDATE (→aprobado) | Notifica al líder |
| `trigger_talleres_ubicacion` | `talleres` | BEFORE INSERT/UPDATE | Genera columna `ubicacion` geography |
| `*_updated_at` (varios) | Múltiples | BEFORE UPDATE | Mantiene `updated_at = NOW()` |

---

## Storage Buckets

| Bucket | Contenido | Acceso |
|--------|-----------|--------|
| `avatars` | Fotos de perfil | Público |
| `posts` | Imágenes/videos de posts | Público |
| `eventos` | Fotos de eventos | Público |
| `grupos` | Fotos de grupos | Público |

---

## Edge Functions

| Función | Invocada por | Descripción |
|---------|-------------|-------------|
| `send-event-notification` | `trigger_notify_new_event` | Push al crear evento |
| `send-session-notification` | Triggers de sesión | Push al iniciar/finalizar rodada o aprobar participante |
| `send-event-reminders` | `pg_cron` (job diario) | Recordatorios 24h y 2h antes del evento |
