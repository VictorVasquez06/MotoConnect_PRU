# Módulo de Perfil - MotoConnect

## Descripción

El módulo de perfil permite a los usuarios ver y editar su información personal, foto de perfil y configuraciones de cuenta.

## Características

- Ver información del perfil
- Editar nombre y apodo
- Cambiar foto de perfil
- Configurar modelo de moto
- Seleccionar color de marcador
- Cerrar sesión

## Archivos del Módulo

### Pantallas

| Archivo | Descripción |
|---------|-------------|
| `presentation/views/profile/profile_screen.dart` | Pantalla de perfil |
| `presentation/views/profile/edit_profile_screen.dart` | Editar perfil |

### BLoC

| Archivo | Descripción |
|---------|-------------|
| `presentation/blocs/profile/profile_bloc.dart` | Lógica de perfil |
| `presentation/blocs/profile/profile_event.dart` | Eventos |
| `presentation/blocs/profile/profile_state.dart` | Estados |

### Servicios

| Archivo | Descripción |
|---------|-------------|
| `services/profile_service.dart` | Servicio de perfil |
| `services/storage_service.dart` | Subida de fotos |
| `data/services/api/user_api_service.dart` | API de usuarios |

### Repositorio

| Archivo | Descripción |
|---------|-------------|
| `data/repositories/user_repository.dart` | Abstracción de usuario |

### Modelo

| Archivo | Descripción |
|---------|-------------|
| `data/models/user_model.dart` | Modelo de usuario |

## Modelo de Datos

### UserModel

```dart
class UserModel {
  final String id;
  final String email;
  final String nombre;
  final String? modeloMoto;
  final String? fotoPerfil;
  final String? apodo;
  final int colorMapa;

  UserModel copyWith({
    String? nombre,
    String? modeloMoto,
    String? fotoPerfil,
    String? apodo,
    int? colorMapa,
  });
}
```

## Estados del ProfileBloc

```dart
abstract class ProfileState {}

class ProfileInitial extends ProfileState {}

class ProfileLoading extends ProfileState {}

class ProfileLoaded extends ProfileState {
  final UserModel user;
  final int routesCount;
  final int eventsCount;
  final int groupsCount;
}

class ProfileUpdating extends ProfileState {
  final UserModel user;
}

class ProfileUpdated extends ProfileState {
  final UserModel user;
}

class ProfileError extends ProfileState {
  final String message;
}
```

## Eventos del ProfileBloc

```dart
abstract class ProfileEvent {}

class LoadProfile extends ProfileEvent {}

class UpdateProfile extends ProfileEvent {
  final String? nombre;
  final String? modeloMoto;
  final String? apodo;
  final int? colorMapa;
}

class UpdateProfilePhoto extends ProfileEvent {
  final String imagePath;
}

class RemoveProfilePhoto extends ProfileEvent {}

class Logout extends ProfileEvent {}
```

## UI del Módulo

### Pantalla de Perfil

```dart
Scaffold(
  appBar: AppBar(
    title: Text('Mi Perfil'),
    actions: [
      IconButton(
        icon: Icon(Icons.edit),
        onPressed: () => _editProfile(),
      ),
    ],
  ),
  body: BlocBuilder<ProfileBloc, ProfileState>(
    builder: (context, state) {
      if (state is ProfileLoading) {
        return Center(child: CircularProgressIndicator());
      }
      if (state is ProfileLoaded) {
        final user = state.user;
        return SingleChildScrollView(
          child: Column(
            children: [
              // Header con foto
              Container(
                padding: EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.orange, Colors.deepOrange],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  children: [
                    // Foto de perfil
                    GestureDetector(
                      onTap: () => _changePhoto(),
                      child: Stack(
                        children: [
                          CircleAvatar(
                            radius: 60,
                            backgroundImage: user.fotoPerfil != null
                              ? NetworkImage(user.fotoPerfil!)
                              : null,
                            child: user.fotoPerfil == null
                              ? Icon(Icons.person, size: 60)
                              : null,
                          ),
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: Container(
                              padding: EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(Icons.camera_alt, size: 20),
                            ),
                          ),
                        ],
                      ),
                    ),

                    SizedBox(height: 16),

                    // Nombre
                    Text(
                      user.nombre,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),

                    // Email
                    Text(
                      user.email,
                      style: TextStyle(color: Colors.white70),
                    ),

                    // Apodo
                    if (user.apodo != null)
                      Chip(
                        avatar: Icon(Icons.badge, size: 16),
                        label: Text(user.apodo!),
                      ),
                  ],
                ),
              ),

              // Estadísticas
              Padding(
                padding: EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildStat('Rutas', state.routesCount.toString()),
                    _buildStat('Eventos', state.eventsCount.toString()),
                    _buildStat('Grupos', state.groupsCount.toString()),
                  ],
                ),
              ),

              Divider(),

              // Información
              _buildInfoTile(
                icon: Icons.motorcycle,
                title: 'Moto',
                value: user.modeloMoto ?? 'No especificado',
              ),
              _buildInfoTile(
                icon: Icons.palette,
                title: 'Color en mapa',
                value: '',
                trailing: CircleAvatar(
                  radius: 12,
                  backgroundColor: MapColors.getColor(user.colorMapa),
                ),
              ),

              Divider(),

              // Cerrar sesión
              ListTile(
                leading: Icon(Icons.logout, color: Colors.red),
                title: Text('Cerrar sesión', style: TextStyle(color: Colors.red)),
                onTap: () => _confirmLogout(),
              ),
            ],
          ),
        );
      }
      return Container();
    },
  ),
)
```

### Pantalla de Edición

```dart
Scaffold(
  appBar: AppBar(
    title: Text('Editar Perfil'),
    actions: [
      TextButton(
        onPressed: _isSaving ? null : _saveProfile,
        child: Text('Guardar'),
      ),
    ],
  ),
  body: Form(
    key: _formKey,
    child: ListView(
      padding: EdgeInsets.all(16),
      children: [
        // Nombre
        TextFormField(
          controller: _nombreController,
          decoration: InputDecoration(
            labelText: 'Nombre',
            prefixIcon: Icon(Icons.person),
          ),
          validator: (v) => v!.isEmpty ? 'Requerido' : null,
        ),

        SizedBox(height: 16),

        // Apodo
        TextFormField(
          controller: _apodoController,
          decoration: InputDecoration(
            labelText: 'Apodo (para grupos)',
            prefixIcon: Icon(Icons.badge),
            helperText: 'Este nombre se mostrará en el mapa grupal',
          ),
        ),

        SizedBox(height: 16),

        // Modelo de moto
        TextFormField(
          controller: _motoController,
          decoration: InputDecoration(
            labelText: 'Modelo de moto',
            prefixIcon: Icon(Icons.motorcycle),
          ),
        ),

        SizedBox(height: 24),

        // Selector de color
        Text('Color en mapa', style: TextStyle(fontWeight: FontWeight.bold)),
        SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: List.generate(10, (index) {
            return GestureDetector(
              onTap: () => setState(() => _selectedColor = index),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: MapColors.getColor(index),
                  shape: BoxShape.circle,
                  border: _selectedColor == index
                    ? Border.all(color: Colors.white, width: 3)
                    : null,
                  boxShadow: _selectedColor == index
                    ? [BoxShadow(blurRadius: 8, color: Colors.black26)]
                    : null,
                ),
              ),
            );
          }),
        ),
      ],
    ),
  ),
)
```

### Selector de Foto

```dart
void _changePhoto() {
  showModalBottomSheet(
    context: context,
    builder: (context) => SafeArea(
      child: Wrap(
        children: [
          ListTile(
            leading: Icon(Icons.photo_camera),
            title: Text('Tomar foto'),
            onTap: () {
              Navigator.pop(context);
              _pickImage(ImageSource.camera);
            },
          ),
          ListTile(
            leading: Icon(Icons.photo_library),
            title: Text('Seleccionar de galería'),
            onTap: () {
              Navigator.pop(context);
              _pickImage(ImageSource.gallery);
            },
          ),
          if (user.fotoPerfil != null)
            ListTile(
              leading: Icon(Icons.delete, color: Colors.red),
              title: Text('Eliminar foto', style: TextStyle(color: Colors.red)),
              onTap: () {
                Navigator.pop(context);
                bloc.add(RemoveProfilePhoto());
              },
            ),
        ],
      ),
    ),
  );
}

Future<void> _pickImage(ImageSource source) async {
  final picker = ImagePicker();
  final image = await picker.pickImage(
    source: source,
    maxWidth: 512,
    maxHeight: 512,
    imageQuality: 80,
  );

  if (image != null) {
    bloc.add(UpdateProfilePhoto(image.path));
  }
}
```

## Flujos de Usuario

### 1. Cargar Perfil

```mermaid
sequenceDiagram
    participant User
    participant ProfileScreen
    participant ProfileBloc
    participant UserRepository
    participant Supabase

    User->>ProfileScreen: Abre perfil
    ProfileScreen->>ProfileBloc: LoadProfile
    ProfileBloc->>UserRepository: getCurrentUserProfile()
    UserRepository->>Supabase: SELECT from usuarios
    Supabase-->>UserRepository: UserModel
    UserRepository->>Supabase: COUNT rutas, eventos, grupos
    Supabase-->>UserRepository: Counts
    UserRepository-->>ProfileBloc: user + stats
    ProfileBloc->>ProfileBloc: emit(ProfileLoaded)
    ProfileScreen-->>User: Mostrar perfil
```

### 2. Actualizar Foto

```mermaid
sequenceDiagram
    participant User
    participant ProfileBloc
    participant StorageService
    participant UserRepository
    participant Storage
    participant Supabase

    User->>ProfileBloc: UpdateProfilePhoto(imagePath)
    ProfileBloc->>StorageService: uploadAvatar(imagePath)
    StorageService->>Storage: upload to 'avatars'
    Storage-->>StorageService: publicUrl
    StorageService-->>ProfileBloc: fotoUrl
    ProfileBloc->>UserRepository: updateProfile(fotoUrl)
    UserRepository->>Supabase: UPDATE usuarios
    Supabase-->>UserRepository: Success
    UserRepository-->>ProfileBloc: Updated user
    ProfileBloc->>ProfileBloc: emit(ProfileUpdated)
```

## Tabla de Base de Datos

```sql
CREATE TABLE usuarios (
    id UUID PRIMARY KEY REFERENCES auth.users(id),
    correo TEXT NOT NULL,
    nombre TEXT NOT NULL,
    modelo_moto TEXT,
    foto_perfil_url TEXT,
    apodo TEXT,
    color_mapa INTEGER DEFAULT 0,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Trigger para actualizar updated_at
CREATE OR REPLACE FUNCTION update_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER usuarios_updated_at
    BEFORE UPDATE ON usuarios
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at();
```

## Storage para Avatares

```dart
// Subir avatar
Future<String> uploadAvatar(String imagePath) async {
  final file = File(imagePath);
  final userId = SupabaseConfig.client.auth.currentUser!.id;
  final fileName = 'avatar_${DateTime.now().millisecondsSinceEpoch}.jpg';
  final path = '$userId/$fileName';

  await SupabaseConfig.client.storage
      .from('avatars')
      .upload(path, file);

  return SupabaseConfig.client.storage
      .from('avatars')
      .getPublicUrl(path);
}
```

## Métodos del UserApiService

| Método | Descripción |
|--------|-------------|
| `getUserProfile(userId)` | Obtener perfil por ID |
| `getCurrentUserProfile()` | Perfil del usuario actual |
| `updateUserProfile(...)` | Actualizar perfil |
| `upsertUserProfile(...)` | Crear o actualizar |
| `deleteUserProfile(userId)` | Eliminar perfil |
| `getUserProfiles(userIds)` | Múltiples perfiles |
| `searchUsersByName(query)` | Buscar por nombre |

## Rutas de Navegación

| Ruta | Pantalla |
|------|----------|
| `/perfil` | ProfileScreen |

---

*Ver también: [AUTH.md](./AUTH.md) para cierre de sesión*
