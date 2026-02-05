import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/config/supabase_config.dart';

part 'profile_event.dart';
part 'profile_state.dart';

/// ProfileBloc - Gestiona el estado de la pantalla de Perfil
///
/// Este BLoC reemplaza a ProfileViewModel.
/// Es responsable de:
/// - Cargar datos del perfil del usuario
/// - Validar y guardar cambios
/// - Gestionar estados de carga y errores
///
/// Nota: Los TextEditingControllers permanecen en la Vista
class ProfileBloc extends Bloc<ProfileEvent, ProfileState> {
  ProfileBloc() : super(const ProfileState()) {
    on<ProfileLoadRequested>(_onLoadRequested);
    on<ProfileNameChanged>(_onNameChanged);
    on<ProfileMotoModelChanged>(_onMotoModelChanged);
    on<ProfileNicknameChanged>(_onNicknameChanged);
    on<ProfileSaveRequested>(_onSaveRequested);
    on<ProfileDeleteRequested>(_onDeleteRequested);
    on<ProfileRefreshRequested>(_onRefreshRequested);
    on<ProfileErrorCleared>(_onErrorCleared);
    on<ProfileChangesDiscarded>(_onChangesDiscarded);
  }

  // Getter para evaluación perezosa de Supabase
  SupabaseClient get _supabase => SupabaseConfig.client;

  /// Carga los datos del perfil
  Future<void> _onLoadRequested(
    ProfileLoadRequested event,
    Emitter<ProfileState> emit,
  ) async {
    emit(state.copyWith(status: ProfileStatus.loading));

    try {
      final supabaseUser = _supabase.auth.currentUser;

      if (supabaseUser == null) {
        emit(state.copyWith(
          status: ProfileStatus.error,
          errorMessage: 'Usuario no autenticado',
        ));
        return;
      }

      final userId = supabaseUser.id;
      final correo = supabaseUser.email ?? 'No disponible';

      // Obtener datos adicionales de la tabla usuarios
      final respuesta = await _supabase
          .from('usuarios')
          .select('nombre, modelo_moto, apodo')
          .eq('id', userId)
          .maybeSingle();

      if (respuesta == null) {
        // Si el perfil no existe, crear uno nuevo
        await _crearPerfilInicial(supabaseUser, emit);
      } else {
        emit(state.copyWith(
          status: ProfileStatus.loaded,
          userId: userId,
          correo: correo,
          nombre: respuesta['nombre'] ?? '',
          modeloMoto: respuesta['modelo_moto'] ?? '',
          apodo: respuesta['apodo'] ?? '',
          hasUnsavedChanges: false,
          clearError: true,
        ));
      }
    } catch (e) {
      emit(state.copyWith(
        status: ProfileStatus.error,
        errorMessage: 'No se pudieron cargar los datos del perfil: ${e.toString()}',
      ));
      debugPrint('Error en ProfileBloc._onLoadRequested: $e');
    }
  }

  /// Crea un perfil inicial para el usuario
  Future<void> _crearPerfilInicial(
    User supabaseUser,
    Emitter<ProfileState> emit,
  ) async {
    try {
      // Extraer nombre de los metadatos o del email
      final nombre = supabaseUser.userMetadata?['nombre'] as String? ??
          supabaseUser.userMetadata?['full_name'] as String? ??
          supabaseUser.userMetadata?['name'] as String? ??
          supabaseUser.email?.split('@')[0] ??
          'Usuario';

      // Crear el perfil en la base de datos
      await _supabase.from('usuarios').insert({
        'id': supabaseUser.id,
        'correo': supabaseUser.email ?? '',
        'nombre': nombre,
        'modelo_moto': null,
      });

      emit(state.copyWith(
        status: ProfileStatus.loaded,
        userId: supabaseUser.id,
        correo: supabaseUser.email ?? 'No disponible',
        nombre: nombre,
        modeloMoto: '',
        apodo: '',
        hasUnsavedChanges: false,
        clearError: true,
      ));

      debugPrint('Perfil inicial creado exitosamente');
    } catch (e) {
      debugPrint('Error al crear perfil inicial: $e');
      // Si falla, usar valores por defecto
      emit(state.copyWith(
        status: ProfileStatus.loaded,
        userId: supabaseUser.id,
        correo: supabaseUser.email ?? 'No disponible',
        nombre: supabaseUser.userMetadata?['nombre'] as String? ?? 'Usuario',
        modeloMoto: '',
        apodo: '',
        hasUnsavedChanges: false,
      ));
    }
  }

  /// Maneja cambio de nombre
  void _onNameChanged(
    ProfileNameChanged event,
    Emitter<ProfileState> emit,
  ) {
    emit(state.copyWith(
      nombre: event.name,
      hasUnsavedChanges: true,
      clearError: true,
    ));
  }

  /// Maneja cambio de modelo de moto
  void _onMotoModelChanged(
    ProfileMotoModelChanged event,
    Emitter<ProfileState> emit,
  ) {
    emit(state.copyWith(
      modeloMoto: event.motoModel,
      hasUnsavedChanges: true,
      clearError: true,
    ));
  }

  /// Maneja cambio de apodo
  void _onNicknameChanged(
    ProfileNicknameChanged event,
    Emitter<ProfileState> emit,
  ) {
    emit(state.copyWith(
      apodo: event.nickname,
      hasUnsavedChanges: true,
      clearError: true,
    ));
  }

  /// Guarda los cambios del perfil
  Future<void> _onSaveRequested(
    ProfileSaveRequested event,
    Emitter<ProfileState> emit,
  ) async {
    // Validación
    if (state.nombre.trim().isEmpty) {
      emit(state.copyWith(
        errorMessage: 'El nombre es obligatorio',
      ));
      return;
    }

    if (state.userId == null) {
      emit(state.copyWith(
        errorMessage: 'Error: No se pudo identificar al usuario',
      ));
      return;
    }

    emit(state.copyWith(status: ProfileStatus.saving));

    try {
      final datosActualizados = {
        'id': state.userId!,
        'correo': state.correo.trim(),
        'nombre': state.nombre.trim(),
        'modelo_moto':
            state.modeloMoto.trim().isEmpty ? null : state.modeloMoto.trim(),
        'apodo': state.apodo.trim().isEmpty ? null : state.apodo.trim(),
      };

      await _supabase.from('usuarios').upsert(datosActualizados);

      emit(state.copyWith(
        status: ProfileStatus.saved,
        hasUnsavedChanges: false,
        clearError: true,
      ));

      // Después de un breve delay, volver al estado loaded
      await Future.delayed(const Duration(milliseconds: 500));
      emit(state.copyWith(status: ProfileStatus.loaded));
    } catch (e) {
      emit(state.copyWith(
        status: ProfileStatus.error,
        errorMessage: 'Error al guardar perfil: ${e.toString()}',
      ));
      debugPrint('Error en ProfileBloc._onSaveRequested: $e');
    }
  }

  /// Elimina la cuenta del usuario
  Future<void> _onDeleteRequested(
    ProfileDeleteRequested event,
    Emitter<ProfileState> emit,
  ) async {
    if (state.userId == null) {
      emit(state.copyWith(
        errorMessage: 'Error: No se pudo identificar al usuario',
      ));
      return;
    }

    emit(state.copyWith(status: ProfileStatus.loading));

    try {
      // Eliminar los datos del usuario de la tabla usuarios
      await _supabase.from('usuarios').delete().eq('id', state.userId!);

      emit(state.copyWith(
        status: ProfileStatus.deleted,
        clearError: true,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: ProfileStatus.error,
        errorMessage: 'Error al eliminar cuenta: ${e.toString()}',
      ));
      debugPrint('Error en ProfileBloc._onDeleteRequested: $e');
    }
  }

  /// Refresca los datos del perfil
  Future<void> _onRefreshRequested(
    ProfileRefreshRequested event,
    Emitter<ProfileState> emit,
  ) async {
    await _onLoadRequested(const ProfileLoadRequested(), emit);
  }

  /// Limpia el mensaje de error
  void _onErrorCleared(
    ProfileErrorCleared event,
    Emitter<ProfileState> emit,
  ) {
    emit(state.copyWith(clearError: true));
  }

  /// Descarta los cambios y recarga los datos
  Future<void> _onChangesDiscarded(
    ProfileChangesDiscarded event,
    Emitter<ProfileState> emit,
  ) async {
    await _onLoadRequested(const ProfileLoadRequested(), emit);
  }
}
