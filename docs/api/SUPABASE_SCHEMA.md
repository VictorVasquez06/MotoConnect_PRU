# Esquema de Base de Datos - Supabase

Este documento describe el esquema completo de la base de datos de MotoConnect en Supabase PostgreSQL.

## Visión General

MotoConnect utiliza Supabase como backend, aprovechando:
- **PostgreSQL** para almacenamiento de datos
- **Supabase Auth** para autenticación
- **Supabase Storage** para archivos multimedia
- **Real-time subscriptions** para actualizaciones en vivo

## Tablas Principales

### 1. usuarios

Almacena los perfiles de usuarios de la aplicación.

```sql
CREATE TABLE usuarios (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    correo TEXT NOT NULL,
    nombre TEXT NOT NULL,
    modelo_moto TEXT,
    foto_perfil_url TEXT,
    apodo TEXT,
    color_mapa INTEGER DEFAULT 0,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

| Columna | Tipo | Descripción |
|---------|------|-------------|
| `id` | UUID | ID del usuario (referencia a auth.users) |
| `correo` | TEXT | Correo electrónico |
| `nombre` | TEXT | Nombre completo |
| `modelo_moto` | TEXT | Modelo de motocicleta (opcional) |
| `foto_perfil_url` | TEXT | URL de foto de perfil en Storage |
| `apodo` | TEXT | Apodo para mostrar en mapa grupal |
| `color_mapa` | INTEGER | Índice de color del marcador (0-9) |
| `created_at` | TIMESTAMP | Fecha de creación |
| `updated_at` | TIMESTAMP | Fecha de última actualización |

**Constante en código**: `ApiConstants.usersTable = 'usuarios'`

---

### 2. rutas_realizadas

Almacena las rutas guardadas por los usuarios.

```sql
CREATE TABLE rutas_realizadas (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    usuario_id UUID NOT NULL REFERENCES usuarios(id) ON DELETE CASCADE,
    nombre TEXT NOT NULL,
    descripcion TEXT,
    origen_lat DOUBLE PRECISION NOT NULL,
    origen_lng DOUBLE PRECISION NOT NULL,
    origen_nombre TEXT,
    destino_lat DOUBLE PRECISION NOT NULL,
    destino_lng DOUBLE PRECISION NOT NULL,
    destino_nombre TEXT,
    distancia_km DOUBLE PRECISION,
    duracion_minutos INTEGER,
    polyline TEXT,
    fecha TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    es_favorita BOOLEAN DEFAULT FALSE,
    tipo TEXT DEFAULT 'normal',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

| Columna | Tipo | Descripción |
|---------|------|-------------|
| `id` | UUID | ID único de la ruta |
| `usuario_id` | UUID | Usuario propietario |
| `nombre` | TEXT | Nombre de la ruta |
| `descripcion` | TEXT | Descripción opcional |
| `origen_lat` | DOUBLE | Latitud del origen |
| `origen_lng` | DOUBLE | Longitud del origen |
| `origen_nombre` | TEXT | Nombre del lugar de origen |
| `destino_lat` | DOUBLE | Latitud del destino |
| `destino_lng` | DOUBLE | Longitud del destino |
| `destino_nombre` | TEXT | Nombre del lugar de destino |
| `distancia_km` | DOUBLE | Distancia en kilómetros |
| `duracion_minutos` | INTEGER | Duración en minutos |
| `polyline` | TEXT | Polyline codificada de Google |
| `fecha` | TIMESTAMP | Fecha de la ruta |
| `es_favorita` | BOOLEAN | Marcada como favorita |
| `tipo` | TEXT | Tipo de ruta (normal, compartida) |

**Constante en código**: `ApiConstants.routesTable = 'rutas_realizadas'`

---

### 3. eventos

Almacena eventos de motociclismo.

```sql
CREATE TABLE eventos (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    organizador_id UUID NOT NULL REFERENCES usuarios(id) ON DELETE CASCADE,
    titulo TEXT NOT NULL,
    descripcion TEXT,
    ubicacion_lat DOUBLE PRECISION NOT NULL,
    ubicacion_lng DOUBLE PRECISION NOT NULL,
    ubicacion_nombre TEXT,
    fecha_inicio TIMESTAMP WITH TIME ZONE NOT NULL,
    fecha_fin TIMESTAMP WITH TIME ZONE,
    imagen_url TEXT,
    max_participantes INTEGER,
    tipo TEXT DEFAULT 'ruta',
    estado TEXT DEFAULT 'activo',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

| Columna | Tipo | Descripción |
|---------|------|-------------|
| `id` | UUID | ID único del evento |
| `organizador_id` | UUID | Usuario organizador |
| `titulo` | TEXT | Título del evento |
| `descripcion` | TEXT | Descripción detallada |
| `ubicacion_lat` | DOUBLE | Latitud del punto de encuentro |
| `ubicacion_lng` | DOUBLE | Longitud del punto de encuentro |
| `ubicacion_nombre` | TEXT | Nombre del lugar |
| `fecha_inicio` | TIMESTAMP | Fecha y hora de inicio |
| `fecha_fin` | TIMESTAMP | Fecha y hora de fin (opcional) |
| `imagen_url` | TEXT | URL de imagen del evento |
| `max_participantes` | INTEGER | Límite de participantes |
| `tipo` | TEXT | Tipo: ruta, encuentro, competencia |
| `estado` | TEXT | Estado: activo, cancelado, finalizado |

**Constante en código**: `ApiConstants.eventsTable = 'eventos'`

---

### 4. participantes_eventos

Relación entre usuarios y eventos.

```sql
CREATE TABLE participantes_eventos (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    evento_id UUID NOT NULL REFERENCES eventos(id) ON DELETE CASCADE,
    usuario_id UUID NOT NULL REFERENCES usuarios(id) ON DELETE CASCADE,
    estado TEXT DEFAULT 'confirmado',
    inscrito_en TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(evento_id, usuario_id)
);
```

| Columna | Tipo | Descripción |
|---------|------|-------------|
| `id` | UUID | ID único |
| `evento_id` | UUID | Evento relacionado |
| `usuario_id` | UUID | Usuario participante |
| `estado` | TEXT | Estado: pendiente, confirmado, cancelado |
| `inscrito_en` | TIMESTAMP | Fecha de inscripción |

**Constante en código**: `ApiConstants.eventParticipantsTable = 'participantes_eventos'`

---

### 5. comentarios_comunidad

Posts/publicaciones de la comunidad.

```sql
CREATE TABLE comentarios_comunidad (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    usuario_id UUID NOT NULL REFERENCES usuarios(id) ON DELETE CASCADE,
    tipo TEXT NOT NULL DEFAULT 'texto',
    contenido TEXT NOT NULL,
    imagen_url TEXT,
    ruta_id UUID REFERENCES rutas_realizadas(id) ON DELETE SET NULL,
    evento_id UUID REFERENCES eventos(id) ON DELETE SET NULL,
    taller_id UUID REFERENCES talleres(id) ON DELETE SET NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

| Columna | Tipo | Descripción |
|---------|------|-------------|
| `id` | UUID | ID único del post |
| `usuario_id` | UUID | Autor del post |
| `tipo` | TEXT | Tipo: texto, ruta_compartida, evento_compartido, taller_compartido |
| `contenido` | TEXT | Contenido del post |
| `imagen_url` | TEXT | URL de imagen adjunta |
| `ruta_id` | UUID | Ruta compartida (opcional) |
| `evento_id` | UUID | Evento compartido (opcional) |
| `taller_id` | UUID | Taller compartido (opcional) |

**Constante en código**: `ApiConstants.postsTable = 'comentarios_comunidad'`

**Tipos de post definidos**:
- `ApiConstants.postTypeText = 'texto'`
- `ApiConstants.postTypeSharedRoute = 'ruta_compartida'`
- `ApiConstants.postTypeSharedEvent = 'evento_compartido'`
- `ApiConstants.postTypeSharedTaller = 'taller_compartido'`

---

### 6. reacciones_comunidad

Reacciones (likes) a los posts.

```sql
CREATE TABLE reacciones_comunidad (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    post_id UUID NOT NULL REFERENCES comentarios_comunidad(id) ON DELETE CASCADE,
    usuario_id UUID NOT NULL REFERENCES usuarios(id) ON DELETE CASCADE,
    tipo TEXT DEFAULT 'like',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(post_id, usuario_id)
);
```

| Columna | Tipo | Descripción |
|---------|------|-------------|
| `id` | UUID | ID único |
| `post_id` | UUID | Post relacionado |
| `usuario_id` | UUID | Usuario que reacciona |
| `tipo` | TEXT | Tipo de reacción (like) |

**Constante en código**: `ApiConstants.reactionsTable = 'reacciones_comunidad'`

---

### 7. talleres

Talleres mecánicos de motocicletas.

```sql
CREATE TABLE talleres (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    nombre TEXT NOT NULL,
    descripcion TEXT,
    direccion TEXT NOT NULL,
    ubicacion_lat DOUBLE PRECISION NOT NULL,
    ubicacion_lng DOUBLE PRECISION NOT NULL,
    telefono TEXT,
    whatsapp TEXT,
    email TEXT,
    sitio_web TEXT,
    horario_apertura TEXT,
    horario_cierre TEXT,
    dias_servicio TEXT[],
    servicios TEXT[],
    imagen_url TEXT,
    rating DOUBLE PRECISION DEFAULT 0,
    total_resenas INTEGER DEFAULT 0,
    verificado BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

| Columna | Tipo | Descripción |
|---------|------|-------------|
| `id` | UUID | ID único |
| `nombre` | TEXT | Nombre del taller |
| `descripcion` | TEXT | Descripción |
| `direccion` | TEXT | Dirección física |
| `ubicacion_lat` | DOUBLE | Latitud |
| `ubicacion_lng` | DOUBLE | Longitud |
| `telefono` | TEXT | Número de teléfono |
| `whatsapp` | TEXT | Número de WhatsApp |
| `email` | TEXT | Correo electrónico |
| `sitio_web` | TEXT | Sitio web |
| `horario_apertura` | TEXT | Hora de apertura |
| `horario_cierre` | TEXT | Hora de cierre |
| `dias_servicio` | TEXT[] | Días de atención |
| `servicios` | TEXT[] | Servicios ofrecidos |
| `imagen_url` | TEXT | URL de imagen |
| `rating` | DOUBLE | Calificación promedio |
| `total_resenas` | INTEGER | Número de reseñas |
| `verificado` | BOOLEAN | Taller verificado |

**Constante en código**: `ApiConstants.talleresTable = 'talleres'`

---

### 8. grupos_ruta

Grupos para rutas compartidas.

```sql
CREATE TABLE grupos_ruta (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    creador_id UUID NOT NULL REFERENCES usuarios(id) ON DELETE CASCADE,
    nombre TEXT NOT NULL,
    descripcion TEXT,
    codigo_invitacion TEXT UNIQUE,
    es_privado BOOLEAN DEFAULT FALSE,
    max_miembros INTEGER DEFAULT 20,
    imagen_url TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

| Columna | Tipo | Descripción |
|---------|------|-------------|
| `id` | UUID | ID único |
| `creador_id` | UUID | Usuario creador |
| `nombre` | TEXT | Nombre del grupo |
| `descripcion` | TEXT | Descripción |
| `codigo_invitacion` | TEXT | Código único de invitación |
| `es_privado` | BOOLEAN | Si es privado |
| `max_miembros` | INTEGER | Límite de miembros |
| `imagen_url` | TEXT | URL de imagen |

---

### 9. miembros_grupo

Miembros de grupos de ruta.

```sql
CREATE TABLE miembros_grupo (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    grupo_id UUID NOT NULL REFERENCES grupos_ruta(id) ON DELETE CASCADE,
    usuario_id UUID NOT NULL REFERENCES usuarios(id) ON DELETE CASCADE,
    rol TEXT DEFAULT 'miembro',
    unido_en TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(grupo_id, usuario_id)
);
```

| Columna | Tipo | Descripción |
|---------|------|-------------|
| `id` | UUID | ID único |
| `grupo_id` | UUID | Grupo relacionado |
| `usuario_id` | UUID | Usuario miembro |
| `rol` | TEXT | Rol: admin, miembro |
| `unido_en` | TIMESTAMP | Fecha de unión |

---

### 10. sesiones_ruta_activa

Sesiones de rutas grupales activas.

```sql
CREATE TABLE sesiones_ruta_activa (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    grupo_id UUID NOT NULL REFERENCES grupos_ruta(id) ON DELETE CASCADE,
    iniciador_id UUID NOT NULL REFERENCES usuarios(id) ON DELETE CASCADE,
    estado TEXT DEFAULT 'activa',
    nombre TEXT,
    destino_lat DOUBLE PRECISION,
    destino_lng DOUBLE PRECISION,
    destino_nombre TEXT,
    iniciado_en TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    finalizado_en TIMESTAMP WITH TIME ZONE
);
```

| Columna | Tipo | Descripción |
|---------|------|-------------|
| `id` | UUID | ID único |
| `grupo_id` | UUID | Grupo de la sesión |
| `iniciador_id` | UUID | Usuario que inició |
| `estado` | TEXT | Estado: activa, pausada, finalizada |
| `nombre` | TEXT | Nombre de la sesión |
| `destino_lat` | DOUBLE | Latitud del destino |
| `destino_lng` | DOUBLE | Longitud del destino |
| `destino_nombre` | TEXT | Nombre del destino |
| `iniciado_en` | TIMESTAMP | Fecha de inicio |
| `finalizado_en` | TIMESTAMP | Fecha de fin |

---

### 11. ubicaciones_tiempo_real

Ubicaciones en tiempo real de usuarios en sesiones.

```sql
CREATE TABLE ubicaciones_tiempo_real (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    sesion_id UUID NOT NULL REFERENCES sesiones_ruta_activa(id) ON DELETE CASCADE,
    usuario_id UUID NOT NULL REFERENCES usuarios(id) ON DELETE CASCADE,
    ubicacion_lat DOUBLE PRECISION NOT NULL,
    ubicacion_lng DOUBLE PRECISION NOT NULL,
    velocidad DOUBLE PRECISION,
    direccion DOUBLE PRECISION,
    timestamp TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

| Columna | Tipo | Descripción |
|---------|------|-------------|
| `id` | UUID | ID único |
| `sesion_id` | UUID | Sesión activa |
| `usuario_id` | UUID | Usuario |
| `ubicacion_lat` | DOUBLE | Latitud actual |
| `ubicacion_lng` | DOUBLE | Longitud actual |
| `velocidad` | DOUBLE | Velocidad en km/h |
| `direccion` | DOUBLE | Dirección en grados |
| `timestamp` | TIMESTAMP | Momento de la ubicación |

---

## Storage Buckets

MotoConnect utiliza tres buckets de almacenamiento:

### 1. avatars

Almacena fotos de perfil de usuarios.

```javascript
// Constante en código
ApiConstants.avatarsBucket = 'avatars'

// Estructura de archivos
avatars/
  └── {user_id}/
      └── avatar.{ext}
```

**Políticas**:
- Lectura: Pública
- Escritura: Solo el propietario
- Actualización: Solo el propietario
- Eliminación: Solo el propietario

### 2. posts

Almacena imágenes de publicaciones de la comunidad.

```javascript
// Constante en código
ApiConstants.postsBucket = 'posts'

// Estructura de archivos
posts/
  └── {user_id}/
      └── {post_id}.{ext}
```

**Políticas**:
- Lectura: Pública
- Escritura: Usuarios autenticados
- Eliminación: Solo el autor

### 3. eventos

Almacena fotos de eventos.

```javascript
// Constante en código
ApiConstants.eventsBucket = 'eventos'

// Estructura de archivos
eventos/
  └── {event_id}/
      └── cover.{ext}
```

**Políticas**:
- Lectura: Pública
- Escritura: Solo organizador
- Actualización: Solo organizador

---

## Políticas RLS (Row Level Security)

Supabase utiliza RLS para controlar el acceso a los datos.

### Ejemplo: usuarios

```sql
-- Lectura: Usuarios autenticados pueden leer todos los perfiles
CREATE POLICY "Perfiles visibles para autenticados"
ON usuarios FOR SELECT
TO authenticated
USING (true);

-- Actualización: Solo el propietario puede actualizar su perfil
CREATE POLICY "Usuarios actualizan su perfil"
ON usuarios FOR UPDATE
TO authenticated
USING (auth.uid() = id)
WITH CHECK (auth.uid() = id);
```

### Ejemplo: rutas_realizadas

```sql
-- Lectura: Usuarios ven sus propias rutas
CREATE POLICY "Usuarios leen sus rutas"
ON rutas_realizadas FOR SELECT
TO authenticated
USING (usuario_id = auth.uid());

-- Inserción: Usuarios crean sus propias rutas
CREATE POLICY "Usuarios crean rutas"
ON rutas_realizadas FOR INSERT
TO authenticated
WITH CHECK (usuario_id = auth.uid());

-- Eliminación: Usuarios eliminan sus propias rutas
CREATE POLICY "Usuarios eliminan sus rutas"
ON rutas_realizadas FOR DELETE
TO authenticated
USING (usuario_id = auth.uid());
```

---

## Triggers y Funciones

### Trigger: Crear perfil en registro

```sql
-- Función que crea perfil automáticamente
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.usuarios (id, correo, nombre)
  VALUES (
    NEW.id,
    NEW.email,
    COALESCE(NEW.raw_user_meta_data->>'nombre', '')
  );
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Trigger en auth.users
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();
```

---

## Índices Recomendados

```sql
-- Índices para búsquedas frecuentes
CREATE INDEX idx_rutas_usuario ON rutas_realizadas(usuario_id);
CREATE INDEX idx_eventos_fecha ON eventos(fecha_inicio);
CREATE INDEX idx_posts_usuario ON comentarios_comunidad(usuario_id);
CREATE INDEX idx_posts_fecha ON comentarios_comunidad(created_at DESC);
CREATE INDEX idx_miembros_grupo ON miembros_grupo(grupo_id, usuario_id);
CREATE INDEX idx_ubicaciones_sesion ON ubicaciones_tiempo_real(sesion_id);
```

---

## Constantes en Código

Todas las referencias a tablas están centralizadas en `lib/core/constants/api_constants.dart`:

```dart
class ApiConstants {
  // Tablas
  static const String usersTable = 'usuarios';
  static const String eventsTable = 'eventos';
  static const String routesTable = 'rutas_realizadas';
  static const String talleresTable = 'talleres';
  static const String postsTable = 'comentarios_comunidad';
  static const String eventParticipantsTable = 'participantes_eventos';
  static const String reactionsTable = 'reacciones_comunidad';

  // Buckets
  static const String postsBucket = 'posts';
  static const String avatarsBucket = 'avatars';
  static const String eventsBucket = 'eventos';

  // Límites
  static const int maxPostContentLength = 1000;
  static const int maxCommentLength = 500;
  static const int postsPerPage = 10;
  static const int commentsPerPage = 20;
}
```

---

*Para scripts de creación completos, ver [SUPABASE_SETUP.md](../setup/SUPABASE_SETUP.md)*
