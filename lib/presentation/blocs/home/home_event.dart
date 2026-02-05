part of 'home_bloc.dart';

/// Eventos del HomeBloc
///
/// Define las acciones que pueden ocurrir en la pantalla Home.
sealed class HomeEvent extends Equatable {
  const HomeEvent();

  @override
  List<Object?> get props => [];
}

/// Inicializar Home - cargar datos del usuario
class HomeInitialized extends HomeEvent {
  const HomeInitialized();
}

/// Refrescar datos del usuario
class HomeUserRefreshRequested extends HomeEvent {
  const HomeUserRefreshRequested();
}

/// Solicitud de cierre de sesión
class HomeLogoutRequested extends HomeEvent {
  const HomeLogoutRequested();
}

/// Limpiar mensaje de error
class HomeErrorCleared extends HomeEvent {
  const HomeErrorCleared();
}
