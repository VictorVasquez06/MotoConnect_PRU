# Módulo de Grupos - MotoConnect

## Descripción

El módulo de grupos permite a los usuarios crear y unirse a grupos de motociclistas para organizar rutas grupales con seguimiento en tiempo real.

## Características

- Crear grupos de ruta
- Unirse a grupos por código de invitación
- Solicitudes de unión (grupos privados)
- Gestión de miembros
- Sesiones de ruta compartida
- Seguimiento GPS en tiempo real
- Mapa compartido con ubicación de todos los miembros

## Archivos del Módulo

### Pantallas

| Archivo | Descripción |
|---------|-------------|
| `presentation/views/grupos/grupos_screen.dart` | Lista de mis grupos |
| `presentation/views/grupos/crear_grupo_screen.dart` | Crear nuevo grupo |
| `presentation/views/grupos/editar_grupo_screen.dart` | Editar grupo |
| `presentation/views/grupos/detalle_grupo_screen.dart` | Detalle del grupo |
| `presentation/views/grupos/unirse_grupo_screen.dart` | Unirse con código |
| `presentation/views/grupos/mapa_compartido_screen.dart` | Mapa en tiempo real |

### Widgets

| Archivo | Descripción |
|---------|-------------|
| `presentation/widgets/grupos/solicitudes_pendientes_dialog.dart` | Dialog de solicitudes |

### Modelos

| Archivo | Descripción |
|---------|-------------|
| `data/models/grupo_ruta_model.dart` | Modelo de grupo |
| `data/models/miembro_grupo_model.dart` | Modelo de miembro |
| `data/models/solicitud_grupo_model.dart` | Modelo de solicitud |
| `data/models/sesion_ruta_activa_model.dart` | Modelo de sesión |
| `data/models/participante_sesion_model.dart` | Participante de sesión |
| `data/models/ruta_sesion_model.dart` | Ruta de sesión |
| `data/models/ubicacion_tiempo_real_model.dart` | Ubicación en tiempo real |
| `data/models/usuario_bloqueado_grupo_model.dart` | Usuario bloqueado |

### Servicios

| Archivo | Descripción |
|---------|-------------|
| `services/location_tracking_service.dart` | Tracking GPS |
| `services/marker_state_manager.dart` | Gestión de marcadores |

### Repositorio

| Archivo | Descripción |
|---------|-------------|
| `data/repositories/grupo_repository.dart` | Abstracción de grupos |

## Modelos de Datos

### GrupoRutaModel

```dart
class GrupoRutaModel {
  final String id;
  final String creadorId;
  final String nombre;
  final String? descripcion;
  final String? codigoInvitacion;
  final bool esPrivado;
  final int maxMiembros;
  final String? imagenUrl;
  final DateTime createdAt;

  // Datos adicionales (joins)
  final int? cantidadMiembros;
  final String? rolUsuarioActual;
  final SesionRutaActivaModel? sesionActiva;
}
```

### MiembroGrupoModel

```dart
class MiembroGrupoModel {
  final String id;
  final String grupoId;
  final String usuarioId;
  final String rol;  // 'admin' o 'miembro'
  final DateTime unidoEn;

  // Datos del usuario (join)
  final String? nombreUsuario;
  final String? apodo;
  final String? fotoPerfilUrl;
  final int? colorMapa;
}
```

### SesionRutaActivaModel

```dart
class SesionRutaActivaModel {
  final String id;
  final String grupoId;
  final String iniciadorId;
  final String estado;  // 'activa', 'pausada', 'finalizada'
  final String? nombre;
  final double? destinoLat;
  final double? destinoLng;
  final String? destinoNombre;
  final DateTime iniciadoEn;
  final DateTime? finalizadoEn;

  // Datos del iniciador (join)
  final String? nombreIniciador;
}
```

### UbicacionTiempoRealModel

```dart
class UbicacionTiempoRealModel {
  final String id;
  final String sesionId;
  final String usuarioId;
  final double ubicacionLat;
  final double ubicacionLng;
  final double? velocidad;
  final double? direccion;
  final DateTime timestamp;

  // Datos del usuario (join)
  final String? nombreUsuario;
  final String? apodo;
  final int? colorMapa;
}
```

## Flujos de Usuario

### 1. Crear Grupo

```mermaid
sequenceDiagram
    participant User
    participant CrearGrupo
    participant GrupoRepository
    participant Supabase

    User->>CrearGrupo: Completa formulario
    User->>CrearGrupo: Presiona "Crear"
    CrearGrupo->>GrupoRepository: createGrupo(datos)
    GrupoRepository->>Supabase: INSERT grupos_ruta
    Supabase-->>GrupoRepository: GrupoRutaModel
    GrupoRepository->>Supabase: INSERT miembros_grupo (como admin)
    Supabase-->>GrupoRepository: Success
    GrupoRepository-->>CrearGrupo: grupo
    CrearGrupo-->>User: Navegar a detalle
```

### 2. Unirse por Código

```mermaid
sequenceDiagram
    participant User
    participant UnirseGrupo
    participant GrupoRepository
    participant Supabase

    User->>UnirseGrupo: Ingresa código
    User->>UnirseGrupo: Presiona "Unirse"
    UnirseGrupo->>GrupoRepository: getGrupoByCodigo(codigo)
    GrupoRepository->>Supabase: SELECT by codigo_invitacion
    Supabase-->>GrupoRepository: GrupoRutaModel

    alt Grupo privado
        GrupoRepository->>Supabase: INSERT solicitudes_grupo
        Supabase-->>GrupoRepository: Solicitud pendiente
        UnirseGrupo-->>User: "Solicitud enviada"
    else Grupo público
        GrupoRepository->>Supabase: INSERT miembros_grupo
        Supabase-->>GrupoRepository: Success
        UnirseGrupo-->>User: Navegar a grupo
    end
```

### 3. Iniciar Sesión de Ruta

```mermaid
sequenceDiagram
    participant Admin
    participant DetalleGrupo
    participant GrupoRepository
    participant Supabase
    participant Members

    Admin->>DetalleGrupo: Presiona "Iniciar Ruta"
    DetalleGrupo->>Admin: Seleccionar destino
    Admin->>DetalleGrupo: Confirma destino
    DetalleGrupo->>GrupoRepository: createSesion(grupoId, destino)
    GrupoRepository->>Supabase: INSERT sesiones_ruta_activa
    Supabase-->>GrupoRepository: SesionRutaActivaModel
    DetalleGrupo->>DetalleGrupo: Navegar a MapaCompartido
    Note over Supabase: Realtime notifica a miembros
    Supabase-->>Members: Sesión iniciada
```

### 4. Tracking en Tiempo Real

```mermaid
sequenceDiagram
    participant User
    participant MapaCompartido
    participant TrackingService
    participant Supabase
    participant OtherUsers

    MapaCompartido->>Supabase: Subscribe to ubicaciones_tiempo_real
    MapaCompartido->>TrackingService: startTracking()

    loop Cada 3 segundos
        TrackingService->>TrackingService: getPosition()
        TrackingService->>Supabase: UPSERT ubicacion
        Supabase-->>OtherUsers: Realtime update
        OtherUsers-->>MapaCompartido: Nueva ubicación
        MapaCompartido->>MapaCompartido: Actualizar marcadores
    end

    User->>MapaCompartido: Cierra mapa
    MapaCompartido->>TrackingService: stopTracking()
    MapaCompartido->>Supabase: Unsubscribe
```

## UI del Módulo

### Lista de Grupos

```dart
ListView.builder(
  itemCount: grupos.length,
  itemBuilder: (context, index) {
    final grupo = grupos[index];
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundImage: grupo.imagenUrl != null
            ? NetworkImage(grupo.imagenUrl!)
            : null,
          child: grupo.imagenUrl == null
            ? Icon(Icons.group)
            : null,
        ),
        title: Text(grupo.nombre),
        subtitle: Text('${grupo.cantidadMiembros} miembros'),
        trailing: grupo.sesionActiva != null
          ? Chip(
              avatar: Icon(Icons.directions_bike, size: 16),
              label: Text('En ruta'),
              backgroundColor: Colors.green.shade100,
            )
          : null,
        onTap: () => _openGrupoDetail(grupo.id),
      ),
    );
  },
)
```

### Detalle de Grupo

```dart
Scaffold(
  appBar: AppBar(
    title: Text(grupo.nombre),
    actions: [
      if (isAdmin)
        IconButton(
          icon: Icon(Icons.edit),
          onPressed: () => _editGrupo(),
        ),
      IconButton(
        icon: Icon(Icons.share),
        onPressed: () => _shareCode(),
      ),
    ],
  ),
  body: Column(
    children: [
      // Info del grupo
      Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(grupo.descripcion ?? 'Sin descripción'),
            SizedBox(height: 8),
            Row(
              children: [
                Chip(
                  avatar: Icon(grupo.esPrivado ? Icons.lock : Icons.public, size: 16),
                  label: Text(grupo.esPrivado ? 'Privado' : 'Público'),
                ),
                SizedBox(width: 8),
                Chip(
                  avatar: Icon(Icons.people, size: 16),
                  label: Text('${grupo.cantidadMiembros}/${grupo.maxMiembros}'),
                ),
              ],
            ),
            if (grupo.codigoInvitacion != null) ...[
              SizedBox(height: 16),
              Text('Código de invitación:', style: TextStyle(fontWeight: FontWeight.bold)),
              Row(
                children: [
                  Text(grupo.codigoInvitacion!, style: TextStyle(fontSize: 24, fontFamily: 'monospace')),
                  IconButton(
                    icon: Icon(Icons.copy),
                    onPressed: () => _copyCode(),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),

      Divider(),

      // Lista de miembros
      Expanded(
        child: ListView.builder(
          itemCount: miembros.length,
          itemBuilder: (context, index) {
            final miembro = miembros[index];
            return ListTile(
              leading: CircleAvatar(
                backgroundColor: MapColors.getColor(miembro.colorMapa ?? 0),
                child: Text(miembro.nombreUsuario?[0] ?? '?'),
              ),
              title: Text(miembro.apodo ?? miembro.nombreUsuario ?? 'Usuario'),
              subtitle: Text(miembro.rol == 'admin' ? 'Administrador' : 'Miembro'),
              trailing: isAdmin && miembro.usuarioId != currentUserId
                ? PopupMenuButton(
                    itemBuilder: (context) => [
                      PopupMenuItem(value: 'kick', child: Text('Expulsar')),
                      PopupMenuItem(value: 'block', child: Text('Bloquear')),
                    ],
                  )
                : null,
            );
          },
        ),
      ),
    ],
  ),

  // Botón de acción
  floatingActionButton: grupo.sesionActiva != null
    ? FloatingActionButton.extended(
        icon: Icon(Icons.map),
        label: Text('Ver mapa'),
        onPressed: () => _openMapaCompartido(),
      )
    : isAdmin
      ? FloatingActionButton.extended(
          icon: Icon(Icons.play_arrow),
          label: Text('Iniciar ruta'),
          onPressed: () => _startSesion(),
        )
      : null,
)
```

### Mapa Compartido en Tiempo Real

```dart
Scaffold(
  body: Stack(
    children: [
      // Mapa
      GoogleMap(
        initialCameraPosition: CameraPosition(
          target: _initialPosition,
          zoom: 14,
        ),
        onMapCreated: (controller) {
          _mapController = controller;
        },
        markers: _memberMarkers,
        polylines: sesion.destinoLat != null ? {_routePolyline} : {},
        myLocationEnabled: true,
        myLocationButtonEnabled: false,
      ),

      // Panel superior con info
      Positioned(
        top: 0,
        left: 0,
        right: 0,
        child: SafeArea(
          child: Container(
            margin: EdgeInsets.all(16),
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [BoxShadow(blurRadius: 8, color: Colors.black26)],
            ),
            child: Column(
              children: [
                Text(sesion.nombre ?? 'Ruta grupal', style: TextStyle(fontWeight: FontWeight.bold)),
                if (sesion.destinoNombre != null)
                  Text('Destino: ${sesion.destinoNombre}'),
                Text('${ubicaciones.length} participantes activos'),
              ],
            ),
          ),
        ),
      ),

      // Lista de participantes (colapsable)
      Positioned(
        bottom: 100,
        left: 16,
        right: 16,
        child: Container(
          height: 100,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: ubicaciones.length,
            itemBuilder: (context, index) {
              final ubic = ubicaciones[index];
              return Card(
                child: Padding(
                  padding: EdgeInsets.all(8),
                  child: Column(
                    children: [
                      CircleAvatar(
                        backgroundColor: MapColors.getColor(ubic.colorMapa ?? 0),
                        child: Text(ubic.apodo?[0] ?? '?'),
                      ),
                      Text(ubic.apodo ?? 'Usuario'),
                      Text('${ubic.velocidad?.toStringAsFixed(0) ?? 0} km/h'),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    ],
  ),

  // Controles
  floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
  floatingActionButton: Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      // Centrar en mí
      FloatingActionButton(
        heroTag: 'center',
        child: Icon(Icons.my_location),
        onPressed: () => _centerOnMe(),
      ),
      SizedBox(width: 16),
      // Finalizar (solo admin)
      if (isAdmin)
        FloatingActionButton.extended(
          heroTag: 'end',
          icon: Icon(Icons.stop),
          label: Text('Finalizar'),
          backgroundColor: Colors.red,
          onPressed: () => _endSesion(),
        ),
    ],
  ),
)
```

## Tablas de Base de Datos

```sql
-- Grupos
CREATE TABLE grupos_ruta (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    creador_id UUID NOT NULL REFERENCES usuarios(id) ON DELETE CASCADE,
    nombre TEXT NOT NULL,
    descripcion TEXT,
    codigo_invitacion TEXT UNIQUE,
    es_privado BOOLEAN DEFAULT FALSE,
    max_miembros INTEGER DEFAULT 20,
    imagen_url TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Miembros
CREATE TABLE miembros_grupo (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    grupo_id UUID NOT NULL REFERENCES grupos_ruta(id) ON DELETE CASCADE,
    usuario_id UUID NOT NULL REFERENCES usuarios(id) ON DELETE CASCADE,
    rol TEXT DEFAULT 'miembro',
    unido_en TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(grupo_id, usuario_id)
);

-- Solicitudes
CREATE TABLE solicitudes_grupo (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    grupo_id UUID NOT NULL REFERENCES grupos_ruta(id) ON DELETE CASCADE,
    usuario_id UUID NOT NULL REFERENCES usuarios(id) ON DELETE CASCADE,
    estado TEXT DEFAULT 'pendiente',
    fecha_solicitud TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(grupo_id, usuario_id)
);

-- Sesiones activas
CREATE TABLE sesiones_ruta_activa (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    grupo_id UUID NOT NULL REFERENCES grupos_ruta(id) ON DELETE CASCADE,
    iniciador_id UUID NOT NULL REFERENCES usuarios(id),
    estado TEXT DEFAULT 'activa',
    nombre TEXT,
    destino_lat DOUBLE PRECISION,
    destino_lng DOUBLE PRECISION,
    destino_nombre TEXT,
    iniciado_en TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    finalizado_en TIMESTAMP WITH TIME ZONE
);

-- Ubicaciones en tiempo real
CREATE TABLE ubicaciones_tiempo_real (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    sesion_id UUID NOT NULL REFERENCES sesiones_ruta_activa(id) ON DELETE CASCADE,
    usuario_id UUID NOT NULL REFERENCES usuarios(id),
    ubicacion_lat DOUBLE PRECISION NOT NULL,
    ubicacion_lng DOUBLE PRECISION NOT NULL,
    velocidad DOUBLE PRECISION,
    direccion DOUBLE PRECISION,
    timestamp TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Habilitar realtime para ubicaciones
ALTER PUBLICATION supabase_realtime ADD TABLE ubicaciones_tiempo_real;
```

## Colores de Marcadores

```dart
// lib/utils/map_colors.dart

class MapColors {
  static const List<Color> colors = [
    Colors.red,
    Colors.blue,
    Colors.green,
    Colors.orange,
    Colors.purple,
    Colors.teal,
    Colors.pink,
    Colors.indigo,
    Colors.amber,
    Colors.cyan,
  ];

  static Color getColor(int index) => colors[index % colors.length];

  static String generarColorAleatorio() {
    return Random().nextInt(10).toString();
  }
}
```

## Rutas de Navegación

| Ruta | Pantalla |
|------|----------|
| `/grupos` | GruposScreen |

---

*Ver también: [EVENTS.md](./EVENTS.md) para eventos de grupo*
