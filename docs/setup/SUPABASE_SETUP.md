# Configuración de Supabase - MotoConnect

Esta guía detalla cómo configurar Supabase como backend para MotoConnect.

## Paso 1: Crear Proyecto en Supabase

1. Ve a [supabase.com](https://supabase.com) y crea una cuenta
2. Haz clic en "New Project"
3. Completa los datos:
   - **Name**: MotoConnect
   - **Database Password**: (guarda esta contraseña)
   - **Region**: Elige la más cercana a tus usuarios
4. Espera a que el proyecto se cree (~2 minutos)

## Paso 2: Obtener Credenciales

1. Ve a **Settings** > **API**
2. Copia los siguientes valores:
   - **Project URL**: `https://xxxxx.supabase.co`
   - **anon/public key**: `eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...`

3. Actualiza en el proyecto:

**`lib/core/constants/api_constants.dart`**:
```dart
static const String supabaseUrl = 'https://TU_PROYECTO.supabase.co';
static const String supabaseAnonKey = 'TU_ANON_KEY';
```

**`lib/main.dart`**:
```dart
await SupabaseConfig.initialize(
  url: 'https://TU_PROYECTO.supabase.co',
  anonKey: 'TU_ANON_KEY',
);
```

## Paso 3: Crear Tablas

Ve a **SQL Editor** en Supabase y ejecuta los siguientes scripts:

### 3.1 Tabla usuarios

```sql
-- Tabla de usuarios/perfiles
CREATE TABLE IF NOT EXISTS public.usuarios (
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

-- Índice para búsquedas por nombre
CREATE INDEX IF NOT EXISTS idx_usuarios_nombre ON public.usuarios(nombre);

-- Trigger para crear perfil automáticamente al registrarse
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO public.usuarios (id, correo, nombre, color_mapa)
    VALUES (
        NEW.id,
        NEW.email,
        COALESCE(NEW.raw_user_meta_data->>'nombre', NEW.raw_user_meta_data->>'full_name', ''),
        floor(random() * 10)::int
    );
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Eliminar trigger si existe y crear nuevo
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();
```

### 3.2 Tabla rutas_realizadas

```sql
-- Tabla de rutas
CREATE TABLE IF NOT EXISTS public.rutas_realizadas (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    usuario_id UUID NOT NULL REFERENCES public.usuarios(id) ON DELETE CASCADE,
    nombre_ruta TEXT NOT NULL,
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

-- Índices
CREATE INDEX IF NOT EXISTS idx_rutas_usuario ON public.rutas_realizadas(usuario_id);
CREATE INDEX IF NOT EXISTS idx_rutas_fecha ON public.rutas_realizadas(fecha DESC);
```

### 3.3 Tabla eventos

```sql
-- Tabla de eventos
CREATE TABLE IF NOT EXISTS public.eventos (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    creado_por UUID NOT NULL REFERENCES public.usuarios(id) ON DELETE CASCADE,
    titulo TEXT NOT NULL,
    descripcion TEXT,
    fecha_hora TIMESTAMP WITH TIME ZONE NOT NULL,
    punto_encuentro TEXT NOT NULL,
    punto_encuentro_lat DOUBLE PRECISION,
    punto_encuentro_lng DOUBLE PRECISION,
    destino TEXT,
    destino_lat DOUBLE PRECISION,
    destino_lng DOUBLE PRECISION,
    foto_url TEXT,
    grupo_id UUID,
    is_public BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Índices
CREATE INDEX IF NOT EXISTS idx_eventos_fecha ON public.eventos(fecha_hora);
CREATE INDEX IF NOT EXISTS idx_eventos_creador ON public.eventos(creado_por);
```

### 3.4 Tabla participantes_eventos

```sql
-- Tabla de participantes de eventos
CREATE TABLE IF NOT EXISTS public.participantes_eventos (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    evento_id UUID NOT NULL REFERENCES public.eventos(id) ON DELETE CASCADE,
    usuario_id UUID NOT NULL REFERENCES public.usuarios(id) ON DELETE CASCADE,
    estado TEXT DEFAULT 'confirmado',
    fecha_registro TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(evento_id, usuario_id)
);

-- Índices
CREATE INDEX IF NOT EXISTS idx_participantes_evento ON public.participantes_eventos(evento_id);
CREATE INDEX IF NOT EXISTS idx_participantes_usuario ON public.participantes_eventos(usuario_id);
```

### 3.5 Tabla comentarios_comunidad (Posts)

```sql
-- Tabla de publicaciones de comunidad
CREATE TABLE IF NOT EXISTS public.comentarios_comunidad (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    usuario_id UUID NOT NULL REFERENCES public.usuarios(id) ON DELETE CASCADE,
    tipo TEXT NOT NULL DEFAULT 'texto',
    contenido TEXT,
    imagen_url TEXT,
    referencia_ruta_id UUID REFERENCES public.rutas_realizadas(id) ON DELETE SET NULL,
    referencia_evento_id UUID REFERENCES public.eventos(id) ON DELETE SET NULL,
    referencia_taller_id UUID,
    fecha TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Índices
CREATE INDEX IF NOT EXISTS idx_posts_usuario ON public.comentarios_comunidad(usuario_id);
CREATE INDEX IF NOT EXISTS idx_posts_fecha ON public.comentarios_comunidad(fecha DESC);
```

### 3.6 Tabla likes

```sql
-- Tabla de likes
CREATE TABLE IF NOT EXISTS public.likes (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    post_id UUID NOT NULL REFERENCES public.comentarios_comunidad(id) ON DELETE CASCADE,
    usuario_id UUID NOT NULL REFERENCES public.usuarios(id) ON DELETE CASCADE,
    fecha TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(post_id, usuario_id)
);

-- Índices
CREATE INDEX IF NOT EXISTS idx_likes_post ON public.likes(post_id);
```

### 3.7 Tabla comentarios

```sql
-- Tabla de comentarios en posts
CREATE TABLE IF NOT EXISTS public.comentarios (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    post_id UUID NOT NULL REFERENCES public.comentarios_comunidad(id) ON DELETE CASCADE,
    usuario_id UUID NOT NULL REFERENCES public.usuarios(id) ON DELETE CASCADE,
    contenido TEXT NOT NULL,
    fecha TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Índices
CREATE INDEX IF NOT EXISTS idx_comentarios_post ON public.comentarios(post_id);
```

### 3.8 Tabla talleres

```sql
-- Tabla de talleres mecánicos
CREATE TABLE IF NOT EXISTS public.talleres (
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

### 3.9 Tablas de Grupos

```sql
-- Tabla de grupos de ruta
CREATE TABLE IF NOT EXISTS public.grupos_ruta (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    creador_id UUID NOT NULL REFERENCES public.usuarios(id) ON DELETE CASCADE,
    nombre TEXT NOT NULL,
    descripcion TEXT,
    codigo_invitacion TEXT UNIQUE,
    es_privado BOOLEAN DEFAULT FALSE,
    max_miembros INTEGER DEFAULT 20,
    imagen_url TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Tabla de miembros de grupo
CREATE TABLE IF NOT EXISTS public.miembros_grupo (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    grupo_id UUID NOT NULL REFERENCES public.grupos_ruta(id) ON DELETE CASCADE,
    usuario_id UUID NOT NULL REFERENCES public.usuarios(id) ON DELETE CASCADE,
    rol TEXT DEFAULT 'miembro',
    unido_en TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(grupo_id, usuario_id)
);

-- Tabla de solicitudes de unión
CREATE TABLE IF NOT EXISTS public.solicitudes_grupo (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    grupo_id UUID NOT NULL REFERENCES public.grupos_ruta(id) ON DELETE CASCADE,
    usuario_id UUID NOT NULL REFERENCES public.usuarios(id) ON DELETE CASCADE,
    estado TEXT DEFAULT 'pendiente',
    fecha_solicitud TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(grupo_id, usuario_id)
);

-- Tabla de usuarios bloqueados
CREATE TABLE IF NOT EXISTS public.usuarios_bloqueados_grupo (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    grupo_id UUID NOT NULL REFERENCES public.grupos_ruta(id) ON DELETE CASCADE,
    usuario_id UUID NOT NULL REFERENCES public.usuarios(id) ON DELETE CASCADE,
    bloqueado_por UUID NOT NULL REFERENCES public.usuarios(id),
    fecha_bloqueo TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(grupo_id, usuario_id)
);

-- Índices
CREATE INDEX IF NOT EXISTS idx_miembros_grupo ON public.miembros_grupo(grupo_id);
CREATE INDEX IF NOT EXISTS idx_miembros_usuario ON public.miembros_grupo(usuario_id);
```

### 3.10 Tablas de Sesiones en Tiempo Real

```sql
-- Tabla de sesiones de ruta activa
CREATE TABLE IF NOT EXISTS public.sesiones_ruta_activa (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    grupo_id UUID NOT NULL REFERENCES public.grupos_ruta(id) ON DELETE CASCADE,
    iniciador_id UUID NOT NULL REFERENCES public.usuarios(id) ON DELETE CASCADE,
    estado TEXT DEFAULT 'activa',
    nombre TEXT,
    destino_lat DOUBLE PRECISION,
    destino_lng DOUBLE PRECISION,
    destino_nombre TEXT,
    iniciado_en TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    finalizado_en TIMESTAMP WITH TIME ZONE
);

-- Tabla de ubicaciones en tiempo real
CREATE TABLE IF NOT EXISTS public.ubicaciones_tiempo_real (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    sesion_id UUID NOT NULL REFERENCES public.sesiones_ruta_activa(id) ON DELETE CASCADE,
    usuario_id UUID NOT NULL REFERENCES public.usuarios(id) ON DELETE CASCADE,
    ubicacion_lat DOUBLE PRECISION NOT NULL,
    ubicacion_lng DOUBLE PRECISION NOT NULL,
    velocidad DOUBLE PRECISION,
    direccion DOUBLE PRECISION,
    timestamp TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Índices
CREATE INDEX IF NOT EXISTS idx_ubicaciones_sesion ON public.ubicaciones_tiempo_real(sesion_id);
CREATE INDEX IF NOT EXISTS idx_ubicaciones_usuario ON public.ubicaciones_tiempo_real(usuario_id);
CREATE INDEX IF NOT EXISTS idx_ubicaciones_timestamp ON public.ubicaciones_tiempo_real(timestamp DESC);
```

## Paso 4: Configurar Storage

1. Ve a **Storage** en Supabase
2. Crea los siguientes buckets:

### Bucket: avatars
```sql
-- Crear bucket para avatares
INSERT INTO storage.buckets (id, name, public)
VALUES ('avatars', 'avatars', true);
```

### Bucket: posts
```sql
-- Crear bucket para imágenes de posts
INSERT INTO storage.buckets (id, name, public)
VALUES ('posts', 'posts', true);
```

### Bucket: eventos
```sql
-- Crear bucket para fotos de eventos
INSERT INTO storage.buckets (id, name, public)
VALUES ('eventos', 'eventos', true);
```

## Paso 5: Configurar Políticas RLS

### Políticas para usuarios

```sql
-- Habilitar RLS
ALTER TABLE public.usuarios ENABLE ROW LEVEL SECURITY;

-- Política de lectura: todos pueden ver perfiles
CREATE POLICY "Perfiles visibles para todos" ON public.usuarios
    FOR SELECT USING (true);

-- Política de inserción: solo el propio usuario
CREATE POLICY "Usuarios insertan su perfil" ON public.usuarios
    FOR INSERT WITH CHECK (auth.uid() = id);

-- Política de actualización: solo el propio usuario
CREATE POLICY "Usuarios actualizan su perfil" ON public.usuarios
    FOR UPDATE USING (auth.uid() = id);
```

### Políticas para rutas

```sql
-- Habilitar RLS
ALTER TABLE public.rutas_realizadas ENABLE ROW LEVEL SECURITY;

-- Política de lectura: usuario ve sus rutas
CREATE POLICY "Usuarios leen sus rutas" ON public.rutas_realizadas
    FOR SELECT USING (auth.uid() = usuario_id);

-- Política de inserción
CREATE POLICY "Usuarios crean rutas" ON public.rutas_realizadas
    FOR INSERT WITH CHECK (auth.uid() = usuario_id);

-- Política de actualización
CREATE POLICY "Usuarios actualizan sus rutas" ON public.rutas_realizadas
    FOR UPDATE USING (auth.uid() = usuario_id);

-- Política de eliminación
CREATE POLICY "Usuarios eliminan sus rutas" ON public.rutas_realizadas
    FOR DELETE USING (auth.uid() = usuario_id);
```

### Políticas para posts

```sql
-- Habilitar RLS
ALTER TABLE public.comentarios_comunidad ENABLE ROW LEVEL SECURITY;

-- Política de lectura: todos pueden ver posts
CREATE POLICY "Posts visibles para todos" ON public.comentarios_comunidad
    FOR SELECT USING (true);

-- Política de inserción: usuarios autenticados
CREATE POLICY "Usuarios crean posts" ON public.comentarios_comunidad
    FOR INSERT WITH CHECK (auth.uid() = usuario_id);

-- Política de actualización: solo el autor
CREATE POLICY "Usuarios actualizan sus posts" ON public.comentarios_comunidad
    FOR UPDATE USING (auth.uid() = usuario_id);

-- Política de eliminación: solo el autor
CREATE POLICY "Usuarios eliminan sus posts" ON public.comentarios_comunidad
    FOR DELETE USING (auth.uid() = usuario_id);
```

### Políticas para Storage

```sql
-- Política para avatars
CREATE POLICY "Avatars públicos" ON storage.objects
    FOR SELECT USING (bucket_id = 'avatars');

CREATE POLICY "Usuarios suben su avatar" ON storage.objects
    FOR INSERT WITH CHECK (
        bucket_id = 'avatars' AND
        auth.uid()::text = (storage.foldername(name))[1]
    );

CREATE POLICY "Usuarios actualizan su avatar" ON storage.objects
    FOR UPDATE USING (
        bucket_id = 'avatars' AND
        auth.uid()::text = (storage.foldername(name))[1]
    );

-- Política para posts
CREATE POLICY "Posts públicos" ON storage.objects
    FOR SELECT USING (bucket_id = 'posts');

CREATE POLICY "Usuarios suben a posts" ON storage.objects
    FOR INSERT WITH CHECK (
        bucket_id = 'posts' AND
        auth.uid() IS NOT NULL
    );
```

## Paso 6: Configurar Autenticación

1. Ve a **Authentication** > **Providers**
2. Asegúrate que **Email** está habilitado
3. Configura **Google** (ver sección siguiente)

### Configurar Google Auth

1. Ve a **Authentication** > **Providers** > **Google**
2. Habilita el provider
3. Necesitarás:
   - **Client ID**: Del Google Cloud Console
   - **Client Secret**: Del Google Cloud Console
4. Configura las **Redirect URLs**:
   - `https://TU_PROYECTO.supabase.co/auth/v1/callback`

## Paso 7: Habilitar Realtime

Para las ubicaciones en tiempo real:

1. Ve a **Database** > **Replication**
2. Habilita replication para la tabla `ubicaciones_tiempo_real`

```sql
-- También puedes habilitarlo por SQL
ALTER PUBLICATION supabase_realtime ADD TABLE public.ubicaciones_tiempo_real;
```

## Verificación

Ejecuta estas consultas para verificar la configuración:

```sql
-- Verificar tablas
SELECT table_name FROM information_schema.tables
WHERE table_schema = 'public';

-- Verificar buckets
SELECT * FROM storage.buckets;

-- Verificar políticas RLS
SELECT schemaname, tablename, policyname, permissive, roles, cmd, qual
FROM pg_policies
WHERE schemaname = 'public';
```

## Datos de Prueba (Opcional)

```sql
-- Insertar talleres de ejemplo
INSERT INTO public.talleres (nombre, direccion, ubicacion_lat, ubicacion_lng, telefono, servicios, rating)
VALUES
    ('Taller Moto Pro', 'Av. Principal 123', 19.4326, -99.1332, '555-1234', ARRAY['Mecánica general', 'Frenos', 'Suspensión'], 4.5),
    ('Servicio Express Motos', 'Calle Secundaria 456', 19.4200, -99.1500, '555-5678', ARRAY['Cambio de aceite', 'Afinación'], 4.2);
```

---

*Siguiente paso: [GOOGLE_CLOUD_SETUP.md](./GOOGLE_CLOUD_SETUP.md)*
