part of 'home_bloc.dart';

/// Estados posibles de la pantalla Home
enum HomeStatus {
  /// Estado inicial
  initial,

  /// Cargando datos
  loading,

  /// Datos cargados correctamente
  loaded,

  /// Error al cargar datos
  error,

  /// Cerrando sesión
  loggingOut,

  /// Sesión cerrada exitosamente
  loggedOut,
}

/// Estado del HomeBloc
///
/// Representa el estado de la pantalla Home.
class HomeState extends Equatable {
  const HomeState({
    this.status = HomeStatus.initial,
    this.currentUser,
    this.errorMessage,
  });

  /// Estado actual
  final HomeStatus status;

  /// Usuario actual
  final UserModel? currentUser;

  /// Mensaje de error (si existe)
  final String? errorMessage;

  /// Crea una copia del estado con los campos modificados
  HomeState copyWith({
    HomeStatus? status,
    UserModel? currentUser,
    String? errorMessage,
    bool clearError = false,
    bool clearUser = false,
  }) {
    return HomeState(
      status: status ?? this.status,
      currentUser: clearUser ? null : (currentUser ?? this.currentUser),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [status, currentUser, errorMessage];
}
