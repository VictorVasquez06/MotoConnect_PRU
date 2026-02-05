-- ============================================
-- Script SQL: Gestión de Miembros de Grupos
-- ============================================
-- Ejecutar este script en Supabase SQL Editor
-- ============================================

-- ============================================
-- TABLA: usuarios_bloqueados_grupo
-- ============================================
-- Almacena usuarios que no pueden reingresar a un grupo
-- (expulsados por admin o que abandonaron voluntariamente)

CREATE TABLE IF NOT EXISTS usuarios_bloqueados_grupo (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  grupo_id UUID NOT NULL REFERENCES grupos_ruta(id) ON DELETE CASCADE,
  usuario_id UUID NOT NULL REFERENCES usuarios(id) ON DELETE CASCADE,
  bloqueado_por UUID REFERENCES usuarios(id),
  motivo TEXT CHECK (motivo IN ('expulsado', 'abandono')),
  fecha_bloqueo TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(grupo_id, usuario_id)
);

-- Índices para búsquedas eficientes
CREATE INDEX IF NOT EXISTS idx_bloqueados_grupo ON usuarios_bloqueados_grupo(grupo_id);
CREATE INDEX IF NOT EXISTS idx_bloqueados_usuario ON usuarios_bloqueados_grupo(usuario_id);

-- ============================================
-- TABLA: solicitudes_grupo
-- ============================================
-- Lista de espera para usuarios que quieren unirse a un grupo

CREATE TABLE IF NOT EXISTS solicitudes_grupo (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  grupo_id UUID NOT NULL REFERENCES grupos_ruta(id) ON DELETE CASCADE,
  usuario_id UUID NOT NULL REFERENCES usuarios(id) ON DELETE CASCADE,
  estado TEXT DEFAULT 'pendiente' CHECK (estado IN ('pendiente', 'aprobado', 'rechazado')),
  fecha_solicitud TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  fecha_resolucion TIMESTAMP WITH TIME ZONE,
  resuelto_por UUID REFERENCES usuarios(id),
  fue_bloqueado_antes BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(grupo_id, usuario_id)
);

-- Índices para búsquedas eficientes
CREATE INDEX IF NOT EXISTS idx_solicitudes_grupo ON solicitudes_grupo(grupo_id);
CREATE INDEX IF NOT EXISTS idx_solicitudes_estado ON solicitudes_grupo(estado);
CREATE INDEX IF NOT EXISTS idx_solicitudes_usuario ON solicitudes_grupo(usuario_id);

-- ============================================
-- POLÍTICAS RLS: usuarios_bloqueados_grupo
-- ============================================

ALTER TABLE usuarios_bloqueados_grupo ENABLE ROW LEVEL SECURITY;

-- Admins pueden ver bloqueos de su grupo
CREATE POLICY "Admins ven bloqueos de su grupo" ON usuarios_bloqueados_grupo
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM miembros_grupo
      WHERE miembros_grupo.grupo_id = usuarios_bloqueados_grupo.grupo_id
        AND miembros_grupo.usuario_id = auth.uid()
        AND miembros_grupo.es_admin = true
    )
  );

-- Usuario puede verificar su propio bloqueo
CREATE POLICY "Usuario verifica su bloqueo" ON usuarios_bloqueados_grupo
  FOR SELECT USING (usuario_id = auth.uid());

-- Admins pueden crear bloqueos (expulsiones)
CREATE POLICY "Admins crean bloqueos" ON usuarios_bloqueados_grupo
  FOR INSERT WITH CHECK (
    EXISTS (
      SELECT 1 FROM miembros_grupo
      WHERE miembros_grupo.grupo_id = usuarios_bloqueados_grupo.grupo_id
        AND miembros_grupo.usuario_id = auth.uid()
        AND miembros_grupo.es_admin = true
    )
    OR usuario_id = auth.uid()  -- Permitir auto-bloqueo al salir voluntariamente
  );

-- Admins pueden eliminar bloqueos (desbloquear usuarios)
CREATE POLICY "Admins eliminan bloqueos" ON usuarios_bloqueados_grupo
  FOR DELETE USING (
    EXISTS (
      SELECT 1 FROM miembros_grupo
      WHERE miembros_grupo.grupo_id = usuarios_bloqueados_grupo.grupo_id
        AND miembros_grupo.usuario_id = auth.uid()
        AND miembros_grupo.es_admin = true
    )
  );

-- ============================================
-- POLÍTICAS RLS: solicitudes_grupo
-- ============================================

ALTER TABLE solicitudes_grupo ENABLE ROW LEVEL SECURITY;

-- Usuario puede crear su propia solicitud
CREATE POLICY "Usuario crea solicitud" ON solicitudes_grupo
  FOR INSERT WITH CHECK (usuario_id = auth.uid());

-- Usuario puede ver su propia solicitud
CREATE POLICY "Usuario ve su solicitud" ON solicitudes_grupo
  FOR SELECT USING (usuario_id = auth.uid());

-- Admins pueden ver solicitudes de su grupo
CREATE POLICY "Admins ven solicitudes de su grupo" ON solicitudes_grupo
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM miembros_grupo
      WHERE miembros_grupo.grupo_id = solicitudes_grupo.grupo_id
        AND miembros_grupo.usuario_id = auth.uid()
        AND miembros_grupo.es_admin = true
    )
  );

-- Admins pueden actualizar solicitudes de su grupo
CREATE POLICY "Admins actualizan solicitudes" ON solicitudes_grupo
  FOR UPDATE USING (
    EXISTS (
      SELECT 1 FROM miembros_grupo
      WHERE miembros_grupo.grupo_id = solicitudes_grupo.grupo_id
        AND miembros_grupo.usuario_id = auth.uid()
        AND miembros_grupo.es_admin = true
    )
  );

-- Usuario puede reactivar su propia solicitud (rechazada -> pendiente)
CREATE POLICY "Usuario reactiva su solicitud" ON solicitudes_grupo
  FOR UPDATE USING (usuario_id = auth.uid())
  WITH CHECK (usuario_id = auth.uid() AND estado = 'pendiente');

-- Admins pueden eliminar solicitudes de su grupo
CREATE POLICY "Admins eliminan solicitudes" ON solicitudes_grupo
  FOR DELETE USING (
    EXISTS (
      SELECT 1 FROM miembros_grupo
      WHERE miembros_grupo.grupo_id = solicitudes_grupo.grupo_id
        AND miembros_grupo.usuario_id = auth.uid()
        AND miembros_grupo.es_admin = true
    )
  );

-- Usuario puede eliminar su propia solicitud pendiente
CREATE POLICY "Usuario elimina su solicitud pendiente" ON solicitudes_grupo
  FOR DELETE USING (
    usuario_id = auth.uid() AND estado = 'pendiente'
  );

-- ============================================
-- VISTA: vista_solicitudes_grupo
-- ============================================
-- Para obtener solicitudes con información del usuario

CREATE OR REPLACE VIEW vista_solicitudes_grupo AS
SELECT
  s.id,
  s.grupo_id,
  s.usuario_id,
  s.estado,
  s.fecha_solicitud,
  s.fecha_resolucion,
  s.resuelto_por,
  s.fue_bloqueado_antes,
  s.created_at,
  u.nombre,
  u.apodo,
  u.foto_perfil_url
FROM solicitudes_grupo s
LEFT JOIN usuarios u ON s.usuario_id = u.id;

-- ============================================
-- COMENTARIOS DESCRIPTIVOS
-- ============================================

COMMENT ON TABLE usuarios_bloqueados_grupo IS 'Registro de usuarios bloqueados de grupos (expulsados o que abandonaron)';
COMMENT ON TABLE solicitudes_grupo IS 'Lista de espera de solicitudes para unirse a grupos';

COMMENT ON COLUMN usuarios_bloqueados_grupo.motivo IS 'Razón del bloqueo: expulsado (por admin) o abandono (voluntario)';
COMMENT ON COLUMN solicitudes_grupo.fue_bloqueado_antes IS 'Indica si el usuario estuvo bloqueado previamente (ex-miembro)';
