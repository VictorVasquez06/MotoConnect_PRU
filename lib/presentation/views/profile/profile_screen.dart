/// Pantalla de Perfil
///
/// Responsabilidades:
/// - Mostrar y editar información del usuario
/// - Manejar foto de perfil
/// - Cerrar sesión
///
/// Patrón: MVVM + BLoC
/// - Esta es la View (solo UI)
/// - Usa ProfileBloc para la lógica de datos del perfil
/// - Manejo de imagen permanece en la Vista (operaciones de UI)
library;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import '../../../services/storage_service.dart';
import '../../blocs/profile/profile_bloc.dart';
import '../../blocs/auth/auth/auth_bloc.dart';
import '../../blocs/theme/theme_cubit.dart';

class PerfilScreen extends StatelessWidget {
  const PerfilScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ProfileBloc()..add(const ProfileLoadRequested()),
      child: const _PerfilScreenBody(),
    );
  }
}

class _PerfilScreenBody extends StatefulWidget {
  const _PerfilScreenBody();

  @override
  State<_PerfilScreenBody> createState() => _PerfilScreenBodyState();
}

class _PerfilScreenBodyState extends State<_PerfilScreenBody> {
  final _formKey = GlobalKey<FormState>();
  final _nombreController = TextEditingController();
  final _correoController = TextEditingController();
  final _modeloMotoController = TextEditingController();
  final _apodoController = TextEditingController();

  bool _subiendoImagen = false;
  String? _avatarUrl;
  String? _appVersion;
  final StorageService _storageService = StorageService();
  final ImagePicker _imagePicker = ImagePicker();

  @override
  void initState() {
    super.initState();
    PackageInfo.fromPlatform().then((info) {
      if (mounted) {
        setState(() {
          _appVersion = '${info.version} (Build ${info.buildNumber})';
        });
      }
    });
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _correoController.dispose();
    _modeloMotoController.dispose();
    _apodoController.dispose();
    super.dispose();
  }

  void _syncControllersWithState(ProfileState state) {
    if (_nombreController.text != state.nombre) {
      _nombreController.text = state.nombre;
    }
    if (_correoController.text != state.correo) {
      _correoController.text = state.correo;
    }
    if (_modeloMotoController.text != state.modeloMoto) {
      _modeloMotoController.text = state.modeloMoto;
    }
    if (_apodoController.text != state.apodo) {
      _apodoController.text = state.apodo;
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ProfileBloc, ProfileState>(
      listener: (context, state) {
        // Sincronizar controllers cuando se cargan datos
        if (state.status == ProfileStatus.loaded ||
            state.status == ProfileStatus.saved) {
          _syncControllersWithState(state);
          _loadAvatarUrl();
        }

        // Mostrar mensajes de éxito/error
        if (state.status == ProfileStatus.saved) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Perfil guardado con éxito.')),
          );
        }

        if (state.errorMessage != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.errorMessage!)),
          );
          context.read<ProfileBloc>().add(const ProfileErrorCleared());
        }

        // Manejar cuenta eliminada
        if (state.status == ProfileStatus.deleted) {
          context.read<AuthBloc>().add(const AuthLogoutRequested());
          Navigator.of(context).pushNamedAndRemoveUntil(
            '/login',
            (route) => false,
          );
        }
      },
      builder: (context, state) {
        final isLoading = state.status == ProfileStatus.loading ||
            state.status == ProfileStatus.saving;

        return Scaffold(
          appBar: AppBar(title: const Text('Mi Perfil')),
          body: isLoading && state.nombre.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : Form(
                  key: _formKey,
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(
                      16, 16, 16,
                      MediaQuery.of(context).padding.bottom + 16,
                    ),
                    children: [
                        _buildAvatarSection(state),
                        const SizedBox(height: 24),
                        _buildNombreField(),
                        const SizedBox(height: 16),
                        _buildApodoField(),
                        const SizedBox(height: 16),
                        _buildCorreoField(),
                        const SizedBox(height: 16),
                        _buildModeloMotoField(),
                        const SizedBox(height: 32),
                        _buildGuardarButton(context, state),
                        const SizedBox(height: 24),
                        const Divider(),
                        const SizedBox(height: 16),
                        _buildRutasSection(context),
                        const SizedBox(height: 32),
                        const Divider(),
                        const SizedBox(height: 16),
                        _buildAparienciaSection(context),
                        const SizedBox(height: 32),
                        const Divider(),
                        const SizedBox(height: 16),
                        if (_appVersion != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Text(
                              'Versión $_appVersion',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        _buildCerrarSesionButton(context, state),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
        );
      },
    );
  }

  Widget _buildAvatarSection(ProfileState state) {
    return Center(
      child: Stack(
        children: [
          CircleAvatar(
            radius: 60,
            backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
            backgroundImage:
                _avatarUrl != null ? NetworkImage(_avatarUrl!) : null,
            child: _avatarUrl == null
                ? Icon(Icons.person, size: 60, color: Theme.of(context).colorScheme.onSurfaceVariant)
                : null,
          ),
          if (_subiendoImagen)
            Positioned.fill(
              child: CircleAvatar(
                radius: 60,
                backgroundColor: Colors.black54,
                child: CircularProgressIndicator(color: Theme.of(context).colorScheme.onInverseSurface),
              ),
            ),
          Positioned(
            bottom: 0,
            right: 0,
            child: Container(
              decoration: BoxDecoration(
                color: Theme.of(context).primaryColor,
                shape: BoxShape.circle,
              ),
              child: IconButton(
                icon: const Icon(Icons.camera_alt, color: Colors.white, size: 20),
                onPressed: _subiendoImagen ? null : _mostrarOpcionesFoto,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNombreField() {
    return TextFormField(
      controller: _nombreController,
      decoration: const InputDecoration(
        labelText: 'Nombre',
        border: OutlineInputBorder(),
        prefixIcon: Icon(Icons.person_outline),
      ),
      onChanged: (value) {
        context.read<ProfileBloc>().add(ProfileNameChanged(value));
      },
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'Por favor, ingresa tu nombre';
        }
        return null;
      },
    );
  }

  Widget _buildApodoField() {
    return TextFormField(
      controller: _apodoController,
      decoration: const InputDecoration(
        labelText: 'Apodo',
        hintText: 'Se mostrará en rutas grupales',
        border: OutlineInputBorder(),
        prefixIcon: Icon(Icons.badge),
      ),
      maxLength: 20,
      onChanged: (value) {
        context.read<ProfileBloc>().add(ProfileNicknameChanged(value));
      },
    );
  }

  Widget _buildCorreoField() {
    return TextFormField(
      controller: _correoController,
      decoration: const InputDecoration(
        labelText: 'Correo Electrónico',
        border: OutlineInputBorder(),
        prefixIcon: Icon(Icons.email_outlined),
      ),
      readOnly: true,
    );
  }

  Widget _buildModeloMotoField() {
    return TextFormField(
      controller: _modeloMotoController,
      decoration: const InputDecoration(
        labelText: 'Modelo de Moto',
        hintText: 'Ej: Yamaha MT-07',
        border: OutlineInputBorder(),
        prefixIcon: Icon(Icons.motorcycle_outlined),
      ),
      onChanged: (value) {
        context.read<ProfileBloc>().add(ProfileMotoModelChanged(value));
      },
    );
  }

  Widget _buildGuardarButton(BuildContext context, ProfileState state) {
    final isSaving = state.status == ProfileStatus.saving;
    return ElevatedButton.icon(
      icon: isSaving
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : const Icon(Icons.save_alt_outlined),
      label: Text(isSaving ? 'Guardando...' : 'Guardar Cambios'),
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 12),
        textStyle: const TextStyle(fontSize: 16),
      ),
      onPressed: isSaving
          ? null
          : () {
              if (_formKey.currentState!.validate()) {
                context.read<ProfileBloc>().add(const ProfileSaveRequested());
              }
            },
    );
  }

  Widget _buildRutasSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Mis Rutas Guardadas',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          icon: const Icon(Icons.list_alt_outlined),
          label: const Text('Ver mis rutas'),
          onPressed: () async {
            final resultado = await Navigator.pushNamed(
              context,
              '/rutas-recomendadas',
            );
            if (resultado != null && resultado is Map<String, dynamic>) {
              if (mounted) {
                Navigator.pushNamed(context, '/rutas', arguments: resultado);
              }
            }
          },
        ),
      ],
    );
  }

  Widget _buildAparienciaSection(BuildContext context) {
    return BlocBuilder<ThemeCubit, ThemeMode>(
      builder: (context, themeMode) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Apariencia',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(
                  value: ThemeMode.light,
                  icon: Icon(Icons.light_mode_outlined),
                  label: Text('Claro'),
                ),
                ButtonSegment(
                  value: ThemeMode.system,
                  icon: Icon(Icons.brightness_auto_outlined),
                  label: Text('Sistema'),
                ),
                ButtonSegment(
                  value: ThemeMode.dark,
                  icon: Icon(Icons.dark_mode_outlined),
                  label: Text('Oscuro'),
                ),
              ],
              selected: {themeMode},
              onSelectionChanged: (Set<ThemeMode> selection) {
                context.read<ThemeCubit>().setThemeMode(selection.first);
              },
            ),
          ],
        );
      },
    );
  }

  Widget _buildCerrarSesionButton(BuildContext context, ProfileState state) {
    return ElevatedButton.icon(
      icon: const Icon(Icons.logout),
      label: const Text('Cerrar Sesión'),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 12),
        textStyle: const TextStyle(fontSize: 16),
      ),
      onPressed: state.status == ProfileStatus.loading ? null : _cerrarSesion,
    );
  }

  // ========================================
  // MÉTODOS DE IMAGEN (permanecen en la Vista)
  // ========================================

  Future<void> _loadAvatarUrl() async {
    final userId = context.read<ProfileBloc>().state.userId;
    if (userId == null) return;

    try {
      final respuesta = await Supabase.instance.client
          .from('usuarios')
          .select('foto_perfil_url')
          .eq('id', userId)
          .maybeSingle();

      if (mounted && respuesta != null) {
        setState(() {
          _avatarUrl = respuesta['foto_perfil_url'] as String?;
        });
      }
    } catch (e) {
      debugPrint('Error cargando avatar: $e');
    }
  }

  void _mostrarOpcionesFoto() {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('Tomar foto'),
              onTap: () {
                Navigator.pop(context);
                _tomarFoto();
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Seleccionar de galería'),
              onTap: () {
                Navigator.pop(context);
                _seleccionarDeGaleria();
              },
            ),
            if (_avatarUrl != null)
              ListTile(
                leading: const Icon(Icons.delete, color: Colors.red),
                title: const Text('Eliminar foto',
                    style: TextStyle(color: Colors.red)),
                onTap: () {
                  Navigator.pop(context);
                  _eliminarFoto();
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _tomarFoto() async {
    try {
      final XFile? photo = await _imagePicker.pickImage(
        source: ImageSource.camera,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 70,
      );
      if (photo != null) {
        await _subirImagen(File(photo.path));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al tomar foto: ${e.toString()}')),
        );
      }
    }
  }

  Future<void> _seleccionarDeGaleria() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 70,
      );
      if (image != null) {
        await _subirImagen(File(image.path));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al seleccionar imagen: ${e.toString()}')),
        );
      }
    }
  }

  Future<void> _subirImagen(File imageFile) async {
    final userId = context.read<ProfileBloc>().state.userId;
    if (userId == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error: Usuario no identificado')),
        );
      }
      return;
    }

    setState(() => _subiendoImagen = true);

    try {
      final imageUrl = await _storageService.uploadAvatar(
        imageFile: imageFile,
        userId: userId,
      );

      await Supabase.instance.client
          .from('usuarios')
          .update({'foto_perfil_url': imageUrl}).eq('id', userId);

      if (mounted) {
        setState(() => _avatarUrl = imageUrl);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Foto de perfil actualizada')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al subir imagen: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _subiendoImagen = false);
      }
    }
  }

  Future<void> _eliminarFoto() async {
    final userId = context.read<ProfileBloc>().state.userId;
    if (userId == null) return;

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar foto de perfil'),
        content: const Text(
            '¿Estás seguro de que deseas eliminar tu foto de perfil?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmar != true) return;

    setState(() => _subiendoImagen = true);

    try {
      await _storageService.deleteAvatar(userId: userId);
      await Supabase.instance.client
          .from('usuarios')
          .update({'foto_perfil_url': null}).eq('id', userId);

      if (mounted) {
        setState(() => _avatarUrl = null);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Foto de perfil eliminada')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al eliminar foto: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _subiendoImagen = false);
      }
    }
  }

  Future<void> _cerrarSesion() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cerrar sesión'),
        content: const Text('¿Estás seguro de que deseas cerrar sesión?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );

    if (confirmar != true) return;

    try {
      context.read<AuthBloc>().add(const AuthLogoutRequested());
      if (mounted) {
        Navigator.of(context).pushNamedAndRemoveUntil(
          '/login',
          (route) => false,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al cerrar sesión: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}
