# Módulo de Grupos

## Descripción

Permite crear y administrar grupos de motociclistas. Incluye sistema de solicitudes de ingreso, roles (admin/miembro), bloqueos, y sesiones de rodada en vivo con mapa compartido y GPS en tiempo real.

---

## Archivos

| Archivo | Rol |
|---------|-----|
| `lib/presentation/views/grupos/grupos_screen.dart` | Listado de grupos del usuario |
| `lib/presentation/views/grupos/detalle_grupo_screen.dart` | Detalle, miembros, sesiones |
| `lib/presentation/views/grupos/crear_grupo_screen.dart` | Crear nuevo grupo |
| `lib/presentation/views/grupos/editar_grupo_screen.dart` | Editar grupo |
| `lib/presentation/views/grupos/unirse_grupo_screen.dart` | Unirse por código de invitación |
| `lib/presentation/views/grupos/mapa_compartido_screen.dart` | Mapa en vivo de la sesión |
| `lib/presentation/widgets/grupos/solicitudes_grupo_dialog.dart` | Dialog de solicitudes |
| `lib/presentation/widgets/grupos/solicitudes_pendientes_dialog.dart` | Dialog de pendientes |
| `lib/data/repositories/grupo_repository.dart` | Repositorio (acceso directo a Supabase) |
| `lib/data/models/grupo_ruta_model.dart` | Modelo de grupo |
| `lib/data/models/sesion_ruta_activa_model.dart` | Modelo de sesión activa |
| `lib/data/models/participante_sesion_model.dart` | Modelo de participante |
| `lib/data/models/ubicacion_tiempo_real_model.dart` | Modelo de ubicación GPS |
| `lib/services/location_tracking_service.dart` | Tracking GPS en segundo plano |

---

## Tablas Involucradas

| Tabla | Uso |
|-------|-----|
| `grupos_ruta` | Datos del grupo |
| `miembros_grupo` | Membresía usuario-grupo |
| `solicitudes_grupo` | Solicitudes de ingreso pendientes |
| `usuarios_bloqueados_grupo` | Lista negra del grupo |
| `sesiones_ruta_activa` | Sesiones de rodada en curso |
| `participantes_sesion` | Usuarios en la sesión |
| `rutas_sesion` | Destino compartido de la sesión |
| `ubicaciones_tiempo_real` | GPS en vivo de cada participante |

---

## Código de Invitación

Cada grupo tiene un código único de 6 caracteres sin caracteres ambiguos (sin `I`, `O`, `0`, `1`). Se genera automáticamente con la función SQL `generar_codigo_invitacion()`.

Un usuario puede unirse a un grupo ingresando este código en `UnirseGrupoScreen`.

---

## Roles

| Rol | Permisos |
|-----|----------|
| **Admin** | Editar grupo, aprobar/rechazar solicitudes, bloquear usuarios, iniciar sesiones, expulsar miembros |
| **Miembro** | Ver grupo, participar en sesiones, ver solicitudes propias |

El creador queda automáticamente como admin gracias al trigger `trigger_agregar_creador_admin`.

---

## Flujo de Solicitud de Ingreso

```
Usuario ingresa código → UnirseGrupoScreen
    → GrupoRepository.crearSolicitud(grupoId, usuarioId)
    → INSERT solicitudes_grupo (estado='pendiente')

Admin ve solicitudes → SolicitudesPendientesDialog
    → GrupoRepository.aprobarSolicitud(solicitudId)
    → UPDATE solicitudes_grupo (estado='aprobada')
    → INSERT miembros_grupo
```

---

## Sesiones de Rodada en Vivo

### Crear sesión
```
Admin → CrearSesionDialog → GrupoRepository.crearSesion()
    → INSERT sesiones_ruta_activa
    → Trigger trigger_aprobar_creador
    → INSERT participantes_sesion (iniciada_por, estado='aprobado')
    → Trigger trigger_session_started → Push al grupo
```

### Unirse a sesión
```
Miembro → GrupoRepository.solicitarUnirseASesion()
    → INSERT participantes_sesion (estado='pendiente')

Admin aprueba → GrupoRepository.aprobarParticipante()
    → UPDATE participantes_sesion (estado='aprobado')
    → Trigger trigger_member_joined → Push al líder
```

### Mapa compartido (`MapaCompartidoScreen`)

La pantalla usa `StatefulWidget` (no BLoC) con suscripciones directas a Supabase Realtime:

```dart
// Escuchar ubicaciones en tiempo real
supabase
  .channel('ubicaciones:$sesionId')
  .onPostgresChanges(
    event: PostgresChangeEvent.all,
    table: 'ubicaciones_tiempo_real',
    filter: PostgresChangeFilter(type: FilterType.eq, column: 'sesion_id', value: sesionId),
    callback: (payload) => _actualizarMarcador(payload),
  )
  .subscribe();
```

### Tracking GPS

`LocationTrackingService` ejecuta un **Android Foreground Service** que actualiza la posición cada pocos segundos:

```dart
// UPSERT en ubicaciones_tiempo_real
await supabase.from('ubicaciones_tiempo_real').upsert({
  'sesion_id': sesionId,
  'usuario_id': userId,
  'latitud': position.latitude,
  'longitud': position.longitude,
  'velocidad': position.speed,
  'direccion': position.heading,
});
```

El canal de notificación del foreground service (`geolocator_channel_01`) se pre-crea en `MainActivity.kt` con `IMPORTANCE_LOW` para garantizar visibilidad.

---

## Destino Compartido

El líder puede fijar un destino que todos los participantes ven en el mapa:

```dart
await supabase.from('rutas_sesion').insert({
  'sesion_id': sesionId,
  'destino_lat': lat,
  'destino_lng': lng,
  'destino_nombre': nombre,
  'compartida_por': userId,
});
```

---

## Colores de Marcadores

Cada usuario tiene un `color_mapa` (entero 0-9) en su perfil, que determina el color de su marcador en el mapa compartido. Se asigna aleatoriamente al registrarse y se puede cambiar en el perfil.
