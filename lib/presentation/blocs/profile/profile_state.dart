part of 'profile_bloc.dart';

/// Estados posibles del perfil
enum ProfileStatus {
  /// Estado inicial
  initial,

  /// Cargando datos
  loading,

  /// Datos cargados correctamente
  loaded,

  /// Guardando cambios
  saving,

  /// Cambios guardados exitosamente
  saved,

  /// Error
  error,

  /// Cuenta eliminada
  deleted,
}

/// Estado del ProfileBloc
///
/// Representa el estado de la pantalla de Perfil.
class ProfileState extends Equatable {
  const ProfileState({
    this.status = ProfileStatus.initial,
    this.userId,
    this.nombre = '',
    this.correo = '',
    this.modeloMoto = '',
    this.apodo = '',
    this.hasUnsavedChanges = false,
    this.errorMessage,
  });

  /// Estado actual
  final ProfileStatus status;

  /// ID del usuario
  final String? userId;

  /// Nombre del usuario
  final String nombre;

  /// Correo del usuario
  final String correo;

  /// Modelo de moto
  final String modeloMoto;

  /// Apodo del usuario
  final String apodo;

  /// Indica si hay cambios sin guardar
  final bool hasUnsavedChanges;

  /// Mensaje de error (si existe)
  final String? errorMessage;

  /// Crea una copia del estado con los campos modificados
  ProfileState copyWith({
    ProfileStatus? status,
    String? userId,
    String? nombre,
    String? correo,
    String? modeloMoto,
    String? apodo,
    bool? hasUnsavedChanges,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ProfileState(
      status: status ?? this.status,
      userId: userId ?? this.userId,
      nombre: nombre ?? this.nombre,
      correo: correo ?? this.correo,
      modeloMoto: modeloMoto ?? this.modeloMoto,
      apodo: apodo ?? this.apodo,
      hasUnsavedChanges: hasUnsavedChanges ?? this.hasUnsavedChanges,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        status,
        userId,
        nombre,
        correo,
        modeloMoto,
        apodo,
        hasUnsavedChanges,
        errorMessage,
      ];
}
