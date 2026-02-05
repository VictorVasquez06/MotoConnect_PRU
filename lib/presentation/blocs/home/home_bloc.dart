import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/models/user_model.dart';

part 'home_event.dart';
part 'home_state.dart';

/// HomeBloc - Gestiona el estado de la pantalla Home
///
/// Este BLoC reemplaza a HomeViewModel.
/// Es responsable de:
/// - Cargar información del usuario actual
/// - Manejar el cierre de sesión
/// - Gestionar estados de carga y errores
class HomeBloc extends Bloc<HomeEvent, HomeState> {
  HomeBloc({
    AuthRepository? authRepository,
  })  : _authRepository = authRepository ?? AuthRepository(),
        super(const HomeState()) {
    on<HomeInitialized>(_onInitialized);
    on<HomeUserRefreshRequested>(_onUserRefreshRequested);
    on<HomeLogoutRequested>(_onLogoutRequested);
    on<HomeErrorCleared>(_onErrorCleared);
  }

  final AuthRepository _authRepository;

  /// Inicializa el Home cargando datos del usuario
  Future<void> _onInitialized(
    HomeInitialized event,
    Emitter<HomeState> emit,
  ) async {
    emit(state.copyWith(status: HomeStatus.loading));

    try {
      final user = await _authRepository.getCurrentUser();
      emit(state.copyWith(
        status: HomeStatus.loaded,
        currentUser: user,
        clearError: true,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: HomeStatus.error,
        errorMessage: 'Error al cargar información del usuario',
      ));
      debugPrint('Error inicializando HomeBloc: $e');
    }
  }

  /// Refresca los datos del usuario
  Future<void> _onUserRefreshRequested(
    HomeUserRefreshRequested event,
    Emitter<HomeState> emit,
  ) async {
    try {
      final user = await _authRepository.getCurrentUser();
      emit(state.copyWith(
        currentUser: user,
        clearError: true,
      ));
    } catch (e) {
      emit(state.copyWith(
        errorMessage: 'Error al obtener usuario actual',
      ));
      debugPrint('Error refrescando usuario: $e');
    }
  }

  /// Maneja la solicitud de cierre de sesión
  Future<void> _onLogoutRequested(
    HomeLogoutRequested event,
    Emitter<HomeState> emit,
  ) async {
    emit(state.copyWith(
      status: HomeStatus.loggingOut,
      clearError: true,
    ));

    try {
      await _authRepository.signOut();
      emit(state.copyWith(
        status: HomeStatus.loggedOut,
        clearUser: true,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: HomeStatus.error,
        errorMessage: 'Error al cerrar sesión',
      ));
      debugPrint('Error en logout: $e');
    }
  }

  /// Limpia el mensaje de error
  void _onErrorCleared(
    HomeErrorCleared event,
    Emitter<HomeState> emit,
  ) {
    emit(state.copyWith(clearError: true));
  }
}
