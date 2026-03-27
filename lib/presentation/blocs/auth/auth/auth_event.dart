part of 'auth_bloc.dart';

/// Eventos del AuthBloc
///
/// Define las acciones que pueden ocurrir relacionadas con
/// el estado de autenticación global de la aplicación.
sealed class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

/// Verificar estado de autenticación al iniciar la app
class AuthCheckRequested extends AuthEvent {
  const AuthCheckRequested();
}

/// Login exitoso - notifica al AuthBloc que el usuario se autenticó
class AuthLoginSucceeded extends AuthEvent {
  const AuthLoginSucceeded();
}

/// Solicitud de cierre de sesión
class AuthLogoutRequested extends AuthEvent {
  const AuthLogoutRequested();
}
