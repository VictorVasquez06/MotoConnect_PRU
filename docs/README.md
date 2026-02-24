# MotoConnect - Documentación

## Descripción del Proyecto

**MotoConnect** es una aplicación móvil multiplataforma desarrollada en Flutter, diseñada específicamente para la comunidad de motociclistas. Proporciona herramientas esenciales para planificar rutas, conectar con otros motociclistas, encontrar talleres y participar en eventos.

## Características Principales

### 🏍️ Rutas y Navegación
- Planificación de rutas con puntos de origen y destino
- Navegación turn-by-turn con indicaciones de voz
- Historial de rutas realizadas
- Rutas recomendadas por la comunidad

### 📅 Eventos
- Descubrimiento de eventos de motociclismo
- Creación de eventos propios
- Sistema de inscripción a eventos
- Detalles con ubicación en mapa

### 👥 Comunidad
- Feed de publicaciones de la comunidad
- Compartir fotos, rutas y experiencias
- Sistema de likes y comentarios
- Perfiles de usuario

### 🔧 Talleres
- Búsqueda de talleres mecánicos cercanos
- Información detallada de cada taller
- Reseñas y valoraciones
- Navegación directa al taller

### 👥 Grupos
- Creación de grupos de ruta
- Sesiones de ruta compartida en tiempo real
- Seguimiento de ubicación de miembros
- Sistema de invitaciones y solicitudes

### 👤 Perfil
- Gestión de información personal
- Foto de perfil
- Historial de actividades
- Configuración de cuenta

## Stack Tecnológico

| Categoría | Tecnología |
|-----------|------------|
| **Framework** | Flutter 3.7+ / Dart 3.7+ |
| **Gestión de Estado** | flutter_bloc 8.1+ |
| **Backend** | Supabase (Auth, PostgreSQL, Storage) |
| **Mapas** | Google Maps Flutter |
| **Navegación** | Google Directions API |
| **Lugares** | Google Places API |
| **Autenticación** | Email/Password + Google Sign-In |

## Estructura del Proyecto

```
lib/
├── core/                      # Núcleo de la aplicación
│   ├── config/               # Configuraciones (Supabase)
│   ├── constants/            # Constantes (API, rutas, app)
│   ├── theme/                # Tema de la aplicación
│   └── utils/                # Utilidades (validadores, error handler)
│
├── data/                      # Capa de Datos
│   ├── models/               # Modelos de datos (19 modelos)
│   ├── repositories/         # Repositorios (8 repos)
│   └── services/             # Servicios
│       ├── api/              # Servicios de API (6 servicios)
│       ├── local/            # Servicios locales (cache, storage)
│       └── navigation/       # Servicios de navegación
│
├── domain/                    # Capa de Dominio
│   └── usecases/             # Casos de uso (25 use cases)
│       ├── auth/             # Auth use cases
│       ├── community/        # Community use cases
│       ├── events/           # Events use cases
│       ├── navigation/       # Navigation use cases
│       ├── routes/           # Routes use cases
│       └── talleres/         # Talleres use cases
│
├── presentation/              # Capa de Presentación
│   ├── blocs/                # BLoCs (10 blocs)
│   │   ├── auth/             # AuthBloc, LoginBloc
│   │   ├── community/        # CommunityBloc
│   │   ├── events/           # EventsBloc
│   │   ├── home/             # HomeBloc
│   │   ├── profile/          # ProfileBloc
│   │   ├── routes/           # RoutesBloc, NavigationBloc, SavedRoutesBloc
│   │   └── talleres/         # TalleresBloc
│   ├── views/                # Pantallas (27 screens)
│   │   ├── auth/             # Login, Register, Splash
│   │   ├── community/        # Feed, Create Post, Post Detail
│   │   ├── events/           # Events, Event Detail, Create Event
│   │   ├── grupos/           # Grupos, Crear, Editar, Detalle, Mapa
│   │   ├── home/             # Home Screen
│   │   ├── navigation/       # Navigation Screen
│   │   ├── profile/          # Profile, Edit Profile
│   │   ├── routes/           # Rutas, Saved Routes, Route Detail, Create
│   │   └── talleres/         # Talleres, Taller Detail
│   └── widgets/              # Widgets reutilizables
│
├── services/                  # Servicios adicionales
│   ├── location_tracking_service.dart
│   ├── marker_state_manager.dart
│   ├── navigation_voice_service.dart
│   ├── profile_service.dart
│   └── storage_service.dart
│
└── main.dart                  # Punto de entrada
```

## Estadísticas del Proyecto

| Componente | Cantidad |
|------------|----------|
| Pantallas | 27 |
| Modelos de Datos | 19 |
| BLoCs | 10 |
| Repositorios | 8 |
| Servicios API | 6 |
| Casos de Uso | 25 |

## Documentación

### Arquitectura
- [Visión General de Arquitectura](./architecture/ARCHITECTURE.md)
- [Diagramas](./architecture/DIAGRAMS.md)
- [Patrones de Diseño](./architecture/PATTERNS.md)

### API y Backend
- [Esquema de Base de Datos Supabase](./api/SUPABASE_SCHEMA.md)
- [Integración con Google APIs](./api/GOOGLE_APIS.md)
- [Documentación de Endpoints](./api/ENDPOINTS.md)

### Módulos
- [Autenticación](./modules/AUTH.md)
- [Rutas](./modules/ROUTES.md)
- [Navegación Turn-by-Turn](./modules/NAVIGATION.md)
- [Eventos](./modules/EVENTS.md)
- [Comunidad](./modules/COMMUNITY.md)
- [Talleres](./modules/TALLERES.md)
- [Grupos](./modules/GRUPOS.md)
- [Perfil](./modules/PROFILE.md)

### Configuración
- [Guía de Instalación](./setup/INSTALLATION.md)
- [Configuración de Supabase](./setup/SUPABASE_SETUP.md)
- [Configuración de Google Cloud](./setup/GOOGLE_CLOUD_SETUP.md)
- [Variables de Entorno](./setup/ENVIRONMENT.md)

### Manual de Usuario
- [Guía de Usuario](./user-manual/USER_GUIDE.md)

### Desarrollo
- [Estándares de Código](./development/CODING_STANDARDS.md)
- [Guía de Testing](./development/TESTING.md)
- [Guía de Despliegue](./development/DEPLOYMENT.md)
- [Guía de Contribución](./CONTRIBUTING.md)

## Requisitos Previos

- Flutter SDK 3.7+
- Dart SDK 3.7+
- Android Studio / VS Code
- Cuenta de Supabase
- Cuenta de Google Cloud Platform
- Git

## Inicio Rápido

```bash
# 1. Clonar el repositorio
git clone https://github.com/tu-usuario/motoconnect.git

# 2. Navegar al directorio
cd motoconnect

# 3. Instalar dependencias
flutter pub get

# 4. Configurar variables de entorno (ver docs/setup/ENVIRONMENT.md)

# 5. Ejecutar la aplicación
flutter run
```

## Dependencias Principales

```yaml
dependencies:
  flutter_bloc: ^8.1.3          # Gestión de estado
  supabase_flutter: ^2.9.0      # Backend y Auth
  google_maps_flutter: ^2.12.0  # Mapas
  google_place: ^0.4.7          # Búsqueda de lugares
  geolocator: ^11.0.0           # Ubicación
  google_sign_in: ^6.2.1        # Autenticación con Google
  image_picker: ^1.0.7          # Selección de imágenes
  flutter_tts: ^4.2.0           # Texto a voz
  http: ^0.13.6                 # Peticiones HTTP
```

## Licencia

Este proyecto es privado y de uso exclusivo para el desarrollo de MotoConnect.

## Soporte

Para reportar bugs o solicitar nuevas funcionalidades, por favor crea un issue en el repositorio.

---

*Última actualización: Febrero 2026*
