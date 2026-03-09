# Guía de Contribución — MotoConnect

## Flujo de Trabajo

### Ramas

| Rama | Uso |
|------|-----|
| `main` | Código estable de producción |
| `MotoConnect_1.x.x` | Rama de desarrollo de versión activa |
| `feature/nombre` | Feature específico |
| `fix/nombre` | Corrección de bug |

### Proceso

1. Crear rama desde `main` o la rama de versión activa
2. Desarrollar y hacer commits descriptivos
3. Ejecutar `flutter analyze` — debe estar limpio (0 errores, 0 warnings)
4. Hacer PR hacia `main`

---

## Antes de Hacer un PR

```bash
# 1. Análisis estático
flutter analyze

# 2. Compilación limpia
flutter clean && flutter pub get && flutter build apk --debug

# 3. Revisar que no hay TODOs críticos pendientes sin issue
```

---

## Al Agregar una Nueva Tabla en Supabase

1. Actualizar `docs/api/SUPABASE_SCHEMA.md`
2. Actualizar `Planes/InformeBD.md`
3. Si la tabla tiene RLS con JOINs a otras tablas con RLS, verificar que no hay recursión
4. Agregar la constante en `ApiConstants` si se accede por nombre

## Al Agregar un Nuevo Campo a una Tabla Existente

1. Verificar que el tipo en Dart refleja la nullabilidad de Supabase
2. Actualizar `fromJson`, `toJson` y `copyWith` del modelo
3. Actualizar `SUPABASE_SCHEMA.md`
4. Ejecutar `flutter analyze` para verificar que no quedan referencias obsoletas

## Al Eliminar un Campo de la BD

1. Eliminar el campo del modelo Dart (`fromJson`, `toJson`, `copyWith`, declaración)
2. Eliminar cualquier referencia en use cases, repositorios y servicios
3. Si hay políticas RLS que referencian el campo, actualizarlas antes del DROP
4. Ejecutar la migración en Supabase
5. Ejecutar `flutter analyze` para confirmar 0 errores

---

## Convenciones de Commits

```
feat: descripción breve del feature
fix: descripción del bug corregido
refactor: descripción del cambio de estructura
chore: dependencias, configuración, scripts
docs: actualización de documentación
```
