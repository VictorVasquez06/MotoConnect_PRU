part of 'auth_bloc.dart';

/// Estados posibles de autenticación
enum AuthStatus {
  /// Estado inicial - aún no se ha verificado
  unknown,

  /// Usuario autenticado
  authenticated,

  /// Usuario no autenticado
  unauthenticated,
}

/// Estado del AuthBloc
///
/// Representa el estado global de autenticación de la aplicación.
class AuthState extends Equatable {
  const AuthState._({
    this.status = AuthStatus.unknown,
  });

  /// Estado inicial
  const AuthState.unknown() : this._();

  /// Estado autenticado
  const AuthState.authenticated()
      : this._(status: AuthStatus.authenticated);

  /// Estado no autenticado
  const AuthState.unauthenticated()
      : this._(status: AuthStatus.unauthenticated);

  /// Estado actual de autenticación
  final AuthStatus status;

  @override
  List<Object?> get props => [status];
}
