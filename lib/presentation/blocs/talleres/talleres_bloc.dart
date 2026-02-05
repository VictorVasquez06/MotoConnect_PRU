import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../data/models/taller_model.dart';
import '../../../core/config/supabase_config.dart';

part 'talleres_event.dart';
part 'talleres_state.dart';

/// TalleresBloc - Gestiona el estado de la pantalla de Talleres
///
/// Este BLoC reemplaza a TalleresViewModel.
/// Es responsable de:
/// - Cargar, crear, actualizar y eliminar talleres
/// - Compartir talleres en la comunidad
/// - Cachear nombres de creadores
/// - Filtrar talleres
class TalleresBloc extends Bloc<TalleresEvent, TalleresState> {
  TalleresBloc() : super(const TalleresState()) {
    on<TalleresLoadRequested>(_onLoadRequested);
    on<TalleresRefreshRequested>(_onRefreshRequested);
    on<TallerCreateRequested>(_onCreateRequested);
    on<TallerUpdateRequested>(_onUpdateRequested);
    on<TallerDeleteRequested>(_onDeleteRequested);
    on<TallerShareRequested>(_onShareRequested);
    on<TallerDetailLoadRequested>(_onDetailLoadRequested);
    on<TalleresFilterChanged>(_onFilterChanged);
    on<TalleresErrorCleared>(_onErrorCleared);
  }

  // Getter para evaluación perezosa de Supabase
  SupabaseClient get _supabase => SupabaseConfig.client;

  // Cache de nombres de creadores
  final Map<String, String> _cacheNombresCreadores = {};

  /// Carga la lista de talleres
  Future<void> _onLoadRequested(
    TalleresLoadRequested event,
    Emitter<TalleresState> emit,
  ) async {
    emit(state.copyWith(status: TalleresStatus.loading));

    try {
      final respuesta = await _supabase
          .from('talleres')
          .select('*, usuarios(nombre)')
          .order('nombre', ascending: true);

      final List<Map<String, dynamic>> talleresData =
          List<Map<String, dynamic>>.from(respuesta);

      List<TallerConCreador> tempTalleres = [];

      for (var tallerMap in talleresData) {
        String? nombreCreador;

        // Intentar obtener nombre del creador desde el join
        if (tallerMap['usuarios'] != null &&
            tallerMap['usuarios']['nombre'] != null) {
          nombreCreador = tallerMap['usuarios']['nombre'] as String;
        } else if (tallerMap['creado_por'] != null) {
          nombreCreador = await _obtenerNombreUsuario(
            tallerMap['creado_por'] as String,
          );
        }

        tempTalleres.add(
          TallerConCreador(
            tallerData: tallerMap,
            nombreCreador: nombreCreador ?? 'N/A',
          ),
        );
      }

      emit(state.copyWith(
        status: TalleresStatus.loaded,
        talleres: tempTalleres,
        filteredTalleres: _filterTalleres(tempTalleres, state.filterQuery),
        clearError: true,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: TalleresStatus.error,
        errorMessage: 'Error al cargar talleres: ${e.toString()}',
      ));
      debugPrint('Error en TalleresBloc._onLoadRequested: $e');
    }
  }

  /// Refresca la lista de talleres
  Future<void> _onRefreshRequested(
    TalleresRefreshRequested event,
    Emitter<TalleresState> emit,
  ) async {
    await _onLoadRequested(const TalleresLoadRequested(), emit);
  }

  /// Crea un nuevo taller
  Future<void> _onCreateRequested(
    TallerCreateRequested event,
    Emitter<TalleresState> emit,
  ) async {
    final currentUserUid = _supabase.auth.currentUser?.id;

    if (currentUserUid == null) {
      emit(state.copyWith(errorMessage: 'Debes iniciar sesión'));
      return;
    }

    final nombre = event.tallerData['nombre'] as String?;
    if (nombre == null || nombre.trim().isEmpty) {
      emit(state.copyWith(errorMessage: 'El nombre del taller es obligatorio'));
      return;
    }

    emit(state.copyWith(status: TalleresStatus.saving));

    try {
      final datosParaGuardar = {
        'nombre': event.tallerData['nombre'],
        'direccion': event.tallerData['direccion'],
        'telefono': event.tallerData['telefono'],
        'horario': event.tallerData['horario'],
        'latitud': event.tallerData['latitud'],
        'longitud': event.tallerData['longitud'],
        'creado_por': currentUserUid,
      };

      await _supabase.from('talleres').insert(datosParaGuardar);

      emit(state.copyWith(status: TalleresStatus.saved));

      // Recargar la lista de talleres
      add(const TalleresLoadRequested());
    } catch (e) {
      emit(state.copyWith(
        status: TalleresStatus.error,
        errorMessage: 'Error al crear taller: ${e.toString()}',
      ));
      debugPrint('Error en TalleresBloc._onCreateRequested: $e');
    }
  }

  /// Actualiza un taller existente
  Future<void> _onUpdateRequested(
    TallerUpdateRequested event,
    Emitter<TalleresState> emit,
  ) async {
    final nombre = event.tallerData['nombre'] as String?;
    if (nombre == null || nombre.trim().isEmpty) {
      emit(state.copyWith(errorMessage: 'El nombre del taller es obligatorio'));
      return;
    }

    emit(state.copyWith(status: TalleresStatus.saving));

    try {
      final datosParaActualizar = {
        'nombre': event.tallerData['nombre'],
        'direccion': event.tallerData['direccion'],
        'telefono': event.tallerData['telefono'],
        'horario': event.tallerData['horario'],
        'latitud': event.tallerData['latitud'],
        'longitud': event.tallerData['longitud'],
      };

      await _supabase
          .from('talleres')
          .update(datosParaActualizar)
          .eq('id', event.tallerId);

      emit(state.copyWith(status: TalleresStatus.saved));

      // Recargar la lista de talleres
      add(const TalleresLoadRequested());
    } catch (e) {
      emit(state.copyWith(
        status: TalleresStatus.error,
        errorMessage: 'Error al actualizar taller: ${e.toString()}',
      ));
      debugPrint('Error en TalleresBloc._onUpdateRequested: $e');
    }
  }

  /// Elimina un taller
  Future<void> _onDeleteRequested(
    TallerDeleteRequested event,
    Emitter<TalleresState> emit,
  ) async {
    emit(state.copyWith(status: TalleresStatus.processing));

    try {
      await _supabase.from('talleres').delete().eq('id', event.tallerId);

      // Remover de la lista local
      final updatedTalleres = state.talleres
          .where((t) => t.tallerData['id'] != event.tallerId)
          .toList();

      emit(state.copyWith(
        status: TalleresStatus.deleted,
        talleres: updatedTalleres,
        filteredTalleres: _filterTalleres(updatedTalleres, state.filterQuery),
        clearError: true,
      ));

      await Future.delayed(const Duration(milliseconds: 300));
      emit(state.copyWith(status: TalleresStatus.loaded));
    } catch (e) {
      emit(state.copyWith(
        status: TalleresStatus.error,
        errorMessage: 'Error al eliminar taller: ${e.toString()}',
      ));
      debugPrint('Error en TalleresBloc._onDeleteRequested: $e');
    }
  }

  /// Comparte un taller en la comunidad
  Future<void> _onShareRequested(
    TallerShareRequested event,
    Emitter<TalleresState> emit,
  ) async {
    final currentUserUid = _supabase.auth.currentUser?.id;

    if (currentUserUid == null) {
      emit(state.copyWith(errorMessage: 'Debes iniciar sesión para compartir'));
      return;
    }

    emit(state.copyWith(status: TalleresStatus.processing));

    try {
      // Construir el contenido de la publicación
      String contenidoPublicacion =
          event.message?.trim().isNotEmpty == true ? event.message!.trim() : "";

      contenidoPublicacion +=
          "\n\n¡Revisen este taller!: ${event.tallerData['nombre'] ?? 'Sin nombre'}";

      if (event.tallerData['direccion'] != null &&
          (event.tallerData['direccion'] as String).isNotEmpty) {
        contenidoPublicacion += "\nDirección: ${event.tallerData['direccion']}";
      }

      if (event.tallerData['telefono'] != null &&
          (event.tallerData['telefono'] as String).isNotEmpty) {
        contenidoPublicacion += "\nTeléfono: ${event.tallerData['telefono']}";
      }

      if (event.tallerData['horario'] != null &&
          (event.tallerData['horario'] as String).isNotEmpty) {
        contenidoPublicacion += "\nHorario: ${event.tallerData['horario']}";
      }

      await _supabase.from('comentarios_comunidad').insert({
        'usuario_id': currentUserUid,
        'contenido': contenidoPublicacion,
        'tipo': 'taller_compartido',
        'referencia_taller_id': event.tallerData['id'],
        'fecha': DateTime.now().toIso8601String(),
      });

      emit(state.copyWith(
        status: TalleresStatus.shared,
        clearError: true,
      ));

      await Future.delayed(const Duration(milliseconds: 300));
      emit(state.copyWith(status: TalleresStatus.loaded));
    } catch (e) {
      emit(state.copyWith(
        status: TalleresStatus.error,
        errorMessage: 'Error al compartir taller: ${e.toString()}',
      ));
      debugPrint('Error en TalleresBloc._onShareRequested: $e');
    }
  }

  /// Carga los detalles de un taller
  Future<void> _onDetailLoadRequested(
    TallerDetailLoadRequested event,
    Emitter<TalleresState> emit,
  ) async {
    emit(state.copyWith(status: TalleresStatus.loading));

    try {
      final respuesta = await _supabase
          .from('talleres')
          .select('*, usuarios(nombre)')
          .eq('id', event.tallerId)
          .single();

      final selectedTaller = TallerModel.fromJson(respuesta);

      emit(state.copyWith(
        status: TalleresStatus.loaded,
        selectedTaller: selectedTaller,
        clearError: true,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: TalleresStatus.error,
        errorMessage: 'Error al cargar taller: ${e.toString()}',
        clearSelectedTaller: true,
      ));
      debugPrint('Error en TalleresBloc._onDetailLoadRequested: $e');
    }
  }

  /// Filtra los talleres por query
  void _onFilterChanged(
    TalleresFilterChanged event,
    Emitter<TalleresState> emit,
  ) {
    emit(state.copyWith(
      filterQuery: event.query,
      filteredTalleres: _filterTalleres(state.talleres, event.query),
    ));
  }

  /// Limpia el mensaje de error
  void _onErrorCleared(
    TalleresErrorCleared event,
    Emitter<TalleresState> emit,
  ) {
    emit(state.copyWith(clearError: true));
  }

  /// Filtra talleres por nombre o dirección
  List<TallerConCreador> _filterTalleres(
    List<TallerConCreador> talleres,
    String query,
  ) {
    if (query.trim().isEmpty) {
      return talleres;
    }

    final queryLower = query.toLowerCase();
    return talleres.where((tallerConCreador) {
      final taller = tallerConCreador.tallerData;
      final nombre = (taller['nombre'] as String?)?.toLowerCase() ?? '';
      final direccion = (taller['direccion'] as String?)?.toLowerCase() ?? '';
      return nombre.contains(queryLower) || direccion.contains(queryLower);
    }).toList();
  }

  /// Obtiene el nombre de un usuario por su ID (con cache)
  Future<String?> _obtenerNombreUsuario(String userId) async {
    if (_cacheNombresCreadores.containsKey(userId)) {
      return _cacheNombresCreadores[userId];
    }

    try {
      final respuesta = await _supabase
          .from('usuarios')
          .select('nombre')
          .eq('id', userId)
          .single();

      final nombre = respuesta['nombre'] as String?;
      if (nombre != null) {
        _cacheNombresCreadores[userId] = nombre;
      }
      return nombre;
    } catch (e) {
      debugPrint('Error al obtener nombre de usuario $userId: $e');
      return 'Desconocido';
    }
  }

  /// Verifica si el usuario actual es el creador de un taller
  bool esCreadorDelTaller(Map<String, dynamic> tallerData) {
    final currentUserUid = _supabase.auth.currentUser?.id;
    return currentUserUid != null && tallerData['creado_por'] == currentUserUid;
  }
}
