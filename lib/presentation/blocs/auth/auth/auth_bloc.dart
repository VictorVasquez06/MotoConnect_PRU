import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../../../data/repositories/auth_repository.dart';
import '../../../../services/notification_service.dart';

part 'auth_event.dart';
part 'auth_state.dart';

/// AuthBloc - Gestiona el estado global de autenticación
///
/// Este BLoC reemplaza a SplashViewModel y se provee en main.dart.
/// Es responsable de:
/// - Verificar si hay sesión activa al iniciar la app
/// - Notificar cambios de estado de autenticación
/// - Manejar el cierre de sesión
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({
    AuthRepository? authRepository,
  })  : _authRepository = authRepository ?? AuthRepository(),
        super(const AuthState.unknown()) {
    on<AuthCheckRequested>(_onAuthCheckRequested);
    on<AuthLoginSucceeded>(_onAuthLoginSucceeded);
    on<AuthLogoutRequested>(_onAuthLogoutRequested);
  }

  final AuthRepository _authRepository;

  /// Verifica el estado de autenticación al iniciar
  Future<void> _onAuthCheckRequested(
    AuthCheckRequested event,
    Emitter<AuthState> emit,
  ) async {
    // Pequeño delay para que el splash sea visible
    await Future.delayed(const Duration(seconds: 2));

    try {
      final isAuthenticated = await _authRepository.isAuthenticated();

      if (isAuthenticated) {
        emit(const AuthState.authenticated());
        await NotificationService.instance.refreshToken();
      } else {
        emit(const AuthState.unauthenticated());
      }
    } catch (e) {
      // En caso de error, asume no autenticado
      emit(const AuthState.unauthenticated());
    }
  }

  /// Maneja el evento de login exitoso
  Future<void> _onAuthLoginSucceeded(
    AuthLoginSucceeded event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthState.authenticated());
    await NotificationService.instance.refreshToken();
  }

  /// Maneja la solicitud de cierre de sesión
  Future<void> _onAuthLogoutRequested(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    try {
      await NotificationService.instance.deleteToken();
      await _authRepository.signOut();
    } catch (_) {
      // Ignorar errores de logout
    }
    emit(const AuthState.unauthenticated());
  }
}
