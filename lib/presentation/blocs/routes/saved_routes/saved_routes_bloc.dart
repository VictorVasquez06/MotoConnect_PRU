import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/config/supabase_config.dart';

part 'saved_routes_event.dart';
part 'saved_routes_state.dart';

/// SavedRoutesBloc - Gestiona el estado de la pantalla de Rutas Guardadas
///
/// Este BLoC reemplaza a SavedRoutesViewModel.
/// Es responsable de:
/// - Cargar rutas guardadas del usuario
/// - Eliminar rutas
/// - Compartir rutas en la comunidad
class SavedRoutesBloc extends Bloc<SavedRoutesEvent, SavedRoutesState> {
  SavedRoutesBloc() : super(const SavedRoutesState()) {
    on<SavedRoutesLoadRequested>(_onLoadRequested);
    on<SavedRoutesRefreshRequested>(_onRefreshRequested);
    on<SavedRouteDeleteRequested>(_onDeleteRequested);
    on<SavedRouteShareRequested>(_onShareRequested);
    on<SavedRoutesErrorCleared>(_onErrorCleared);
  }

  // Getter para evaluación perezosa de Supabase
  SupabaseClient get _supabase => SupabaseConfig.client;

  /// Carga las rutas guardadas del usuario
  Future<void> _onLoadRequested(
    SavedRoutesLoadRequested event,
    Emitter<SavedRoutesState> emit,
  ) async {
    emit(state.copyWith(status: SavedRoutesStatus.loading));

    try {
      final currentUserUid = _supabase.auth.currentUser?.id;

      if (currentUserUid == null) {
        emit(state.copyWith(
          status: SavedRoutesStatus.loaded,
          routes: [],
        ));
        return;
      }

      final respuesta = await _supabase
          .from('rutas_realizadas')
          .select()
          .eq('usuario_id', currentUserUid)
          .order('fecha', ascending: false);

      final routes = List<Map<String, dynamic>>.from(respuesta);

      emit(state.copyWith(
        status: SavedRoutesStatus.loaded,
        routes: routes,
        clearError: true,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: SavedRoutesStatus.error,
        errorMessage: 'Error al cargar rutas: ${e.toString()}',
      ));
      debugPrint('Error en SavedRoutesBloc._onLoadRequested: $e');
    }
  }

  /// Refresca las rutas
  Future<void> _onRefreshRequested(
    SavedRoutesRefreshRequested event,
    Emitter<SavedRoutesState> emit,
  ) async {
    await _onLoadRequested(const SavedRoutesLoadRequested(), emit);
  }

  /// Elimina una ruta
  Future<void> _onDeleteRequested(
    SavedRouteDeleteRequested event,
    Emitter<SavedRoutesState> emit,
  ) async {
    emit(state.copyWith(status: SavedRoutesStatus.processing));

    try {
      await _supabase
          .from('rutas_realizadas')
          .delete()
          .eq('id', event.routeId);

      // Remover la ruta de la lista local
      final updatedRoutes = state.routes
          .where((r) => r['id'] != event.routeId)
          .toList();

      emit(state.copyWith(
        status: SavedRoutesStatus.deleted,
        routes: updatedRoutes,
        clearError: true,
      ));

      // Volver al estado loaded después de un breve delay
      await Future.delayed(const Duration(milliseconds: 300));
      emit(state.copyWith(status: SavedRoutesStatus.loaded));
    } catch (e) {
      emit(state.copyWith(
        status: SavedRoutesStatus.error,
        errorMessage: 'Error al eliminar la ruta: ${e.toString()}',
      ));
      debugPrint('Error en SavedRoutesBloc._onDeleteRequested: $e');
    }
  }

  /// Comparte una ruta en la comunidad
  Future<void> _onShareRequested(
    SavedRouteShareRequested event,
    Emitter<SavedRoutesState> emit,
  ) async {
    final currentUserUid = _supabase.auth.currentUser?.id;

    if (currentUserUid == null) {
      emit(state.copyWith(
        errorMessage: 'Debes iniciar sesión para compartir',
      ));
      return;
    }

    emit(state.copyWith(status: SavedRoutesStatus.processing));

    try {
      // Preparar el contenido de la publicación
      String contenido;
      if (event.message != null && event.message!.trim().isNotEmpty) {
        contenido = event.message!.trim();
      } else {
        contenido =
            "¡Echen un vistazo a esta ruta que guardé: ${event.routeData['nombre_ruta'] ?? 'Sin nombre'}!";
      }

      // Crear publicación en la comunidad
      await _supabase.from('comentarios_comunidad').insert({
        'usuario_id': currentUserUid,
        'contenido': contenido,
        'tipo': 'ruta_compartida',
        'referencia_ruta_id': event.routeData['id'],
        'fecha': DateTime.now().toIso8601String(),
      });

      emit(state.copyWith(
        status: SavedRoutesStatus.shared,
        clearError: true,
      ));

      // Volver al estado loaded después de un breve delay
      await Future.delayed(const Duration(milliseconds: 300));
      emit(state.copyWith(status: SavedRoutesStatus.loaded));
    } catch (e) {
      emit(state.copyWith(
        status: SavedRoutesStatus.error,
        errorMessage: 'Error al compartir la ruta: ${e.toString()}',
      ));
      debugPrint('Error en SavedRoutesBloc._onShareRequested: $e');
    }
  }

  /// Limpia el mensaje de error
  void _onErrorCleared(
    SavedRoutesErrorCleared event,
    Emitter<SavedRoutesState> emit,
  ) {
    emit(state.copyWith(clearError: true));
  }
}
