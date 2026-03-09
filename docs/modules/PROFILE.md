# Módulo de Perfil

## Descripción

Permite al usuario ver y editar su información personal: nombre, apodo, modelo de moto, foto de perfil y color del marcador en el mapa compartido.

---

## Archivos

| Archivo | Rol |
|---------|-----|
| `lib/presentation/views/profile/profile_screen.dart` | Ver perfil propio |
| `lib/presentation/views/profile/edit_profile_screen.dart` | Editar datos del perfil |
| `lib/presentation/blocs/profile/profile_bloc.dart` | Estado del módulo |
| `lib/data/models/user_model.dart` | Modelo de usuario |
| `lib/data/repositories/user_repository.dart` | Repositorio |
| `lib/data/services/api/user_api_service.dart` | Servicio Supabase |
| `lib/services/profile_service.dart` | Acceso rápido al perfil activo |
| `lib/services/storage_service.dart` | Subida de imagen de perfil |

---

## Modelo `UserModel`

```dart
class UserModel {
  final String id;
  final String correo;
  final String nombre;
  final String? apodo;
  final String? modeloMoto;
  final String? fotoPerfil;    // URL en Storage (bucket 'avatars')
  final int colorMapa;         // 0-9, color del marcador en sesiones grupales
  final DateTime? createdAt;
}
```

---

## Tabla `usuarios`

Ver esquema en [`api/SUPABASE_SCHEMA.md`](../api/SUPABASE_SCHEMA.md).

Creación automática: al registrarse, el trigger `on_auth_user_created` crea el perfil con email, nombre y `color_mapa` aleatorio.

---

## Foto de Perfil

Las fotos se suben al bucket `avatars` de Supabase Storage con `StorageService`. La URL resultante se guarda en `foto_perfil_url`.

```dart
// Flujo de subida
final url = await storageService.uploadImage(
  bucket: ApiConstants.avatarsBucket,
  path: 'avatars/$userId.jpg',
  file: imageFile,
);
await userRepository.updateProfilePhoto(userId, url);
```

---

## Color del Mapa

El campo `color_mapa` (integer 0-9) determina el color del marcador del usuario en el mapa compartido de sesiones grupales. Se puede cambiar desde la pantalla de edición de perfil. Cada valor mapea a un color en `MapColors` (`lib/utils/map_colors.dart`).

---

## Estado del BLoC (`ProfileBloc`)

```dart
enum ProfileStatus { initial, loading, loaded, updating, updated, error }

class ProfileState {
  final ProfileStatus status;
  final UserModel? user;
  final String? errorMessage;
}

// Eventos
class ProfileLoadRequested extends ProfileEvent {}
class ProfileUpdateRequested extends ProfileEvent {
  final String? nombre;
  final String? apodo;
  final String? modeloMoto;
  final String? fotoUrl;
  final int? colorMapa;
}
```
