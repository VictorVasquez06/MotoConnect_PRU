# MotoConnect — Documentación

Aplicación Flutter para motociclistas. Permite organizar rodadas grupales en tiempo real, registrar rutas, descubrir eventos y talleres, y comunicarse en comunidad.

**Stack:** Flutter 3.x · Dart ^3.7.0 · Supabase · Google Maps · Firebase FCM

---

## Índice

### Configuración
- [Instalación local](setup/INSTALLATION.md)
- [Configuración de Supabase + Notificaciones](setup/SUPABASE_SETUP.md)
- [Configuración de Google Cloud](setup/GOOGLE_CLOUD_SETUP.md)
- [Variables de configuración](setup/ENVIRONMENT.md)

### Arquitectura
- [Clean Architecture — visión general](architecture/ARCHITECTURE.md)
- [Patrones y convenciones](architecture/PATTERNS.md)

### Base de Datos
- [Esquema completo de Supabase](api/SUPABASE_SCHEMA.md)

### Módulos
| Módulo | Descripción |
|--------|-------------|
| [Auth](modules/AUTH.md) | Autenticación con email/password y Google |
| [Grupos](modules/GRUPOS.md) | Grupos de motociclistas y sesiones en vivo |
| [Eventos](modules/EVENTS.md) | Eventos y rodadas organizadas |
| [Rutas](modules/ROUTES.md) | Registro y visualización de rutas |
| [Navegación](modules/NAVIGATION.md) | Turn-by-turn con Google Directions |
| [Talleres](modules/TALLERES.md) | Directorio de talleres mecánicos |
| [Comunidad](modules/COMMUNITY.md) | Feed social de publicaciones |
| [Perfil](modules/PROFILE.md) | Perfil y configuración del usuario |

---

## Estructura del Proyecto

```
lib/
├── core/
│   ├── config/          # SupabaseConfig
│   ├── constants/       # ApiConstants, RouteConstants, AppConstants
│   ├── theme/           # AppTheme (tema oscuro con naranja)
│   └── utils/           # Validators, ErrorHandler
├── data/
│   ├── models/          # Modelos inmutables con fromJson/toJson/copyWith
│   ├── repositories/    # Abstracción entre Use Cases y servicios
│   └── services/
│       ├── api/         # Comunicación directa con Supabase
│       ├── local/       # CacheService, StorageService
│       └── navigation/  # GoogleDirectionsService, NavigationTrackingService
├── domain/
│   └── usecases/        # Lógica de negocio, organizada por módulo
├── presentation/
│   ├── blocs/           # Estado con flutter_bloc
│   ├── views/           # Pantallas organizadas por módulo
│   └── widgets/         # Widgets reutilizables
└── services/            # Servicios globales: Location, Notifications, Storage
```

---

## Convenciones Clave

- Los **modelos** son inmutables y tienen getters de conveniencia en español/inglés
- Los **repositorios** no contienen lógica de negocio; solo delegan a servicios API
- Los **BLoCs** se instancian por pantalla (no globalmente), excepto `AuthBloc` que es global
- La tabla `comentarios_comunidad` es el feed social (nombre histórico, contiene posts)
- La autenticación de Supabase crea automáticamente el perfil en `usuarios` via trigger
