/// Pantalla de Navegación Turn-by-Turn
///
/// Pantalla principal de navegación con:
/// - Mapa de Google Maps con polyline
/// - Panel de instrucciones
/// - Controles de navegación
/// - Manejo de estados (loading, error, navegando)
library;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../blocs/routes/navigation/navigation_bloc.dart';
import '../../widgets/navigation/navigation_panel.dart';
import '../../widgets/navigation/navigation_controls.dart';
import '../../widgets/navigation/navigation_summary_dialog.dart';
import '../../../domain/usecases/navigation/start_navigation_usecase.dart';
import '../../../domain/usecases/navigation/update_navigation_progress_usecase.dart';
import '../../../domain/usecases/navigation/pause_navigation_usecase.dart';
import '../../../domain/usecases/navigation/resume_navigation_usecase.dart';
import '../../../domain/usecases/navigation/end_navigation_usecase.dart';
import '../../../domain/usecases/navigation/recalculate_route_usecase.dart';
import '../../../data/services/navigation/google_directions_service.dart';
import '../../../data/services/navigation/navigation_tracking_service.dart';
import '../../../data/repositories/navigation_repository.dart';
import '../../../services/location_tracking_service.dart';
import '../../../services/navigation_voice_service.dart';
import '../../../core/constants/api_constants.dart';

class NavigationScreen extends StatelessWidget {
  final LatLng destination;
  final String? destinationName;
  final String? sesionGrupalId;

  const NavigationScreen({
    super.key,
    required this.destination,
    this.destinationName,
    this.sesionGrupalId,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) {
        // Crear dependencias
        final directionsService = GoogleDirectionsService(
          apiKey: ApiConstants.googleMapsApiKey,
        );
        final trackingService = NavigationTrackingService();
        final navigationRepository = NavigationRepository();
        final locationService = LocationTrackingService();

        // Crear UseCases
        final startNavigationUseCase = StartNavigationUseCase(
          directionsService: directionsService,
          navigationRepository: navigationRepository,
          locationService: locationService,
        );

        final updateProgressUseCase = UpdateNavigationProgressUseCase(
          trackingService: trackingService,
          navigationRepository: navigationRepository,
        );

        final pauseNavigationUseCase = PauseNavigationUseCase(
          repository: navigationRepository,
          locationService: locationService,
        );

        final resumeNavigationUseCase = ResumeNavigationUseCase(
          repository: navigationRepository,
          locationService: locationService,
        );

        final endNavigationUseCase = EndNavigationUseCase(
          repository: navigationRepository,
          locationService: locationService,
        );

        final recalculateRouteUseCase = RecalculateRouteUseCase(
          directionsService: directionsService,
          locationService: locationService,
        );

        // Crear servicio de voz
        final voiceService = NavigationVoiceService();

        // Crear BLoC
        final bloc = NavigationBloc(
          startNavigationUseCase: startNavigationUseCase,
          updateProgressUseCase: updateProgressUseCase,
          pauseNavigationUseCase: pauseNavigationUseCase,
          resumeNavigationUseCase: resumeNavigationUseCase,
          endNavigationUseCase: endNavigationUseCase,
          recalculateRouteUseCase: recalculateRouteUseCase,
          locationService: locationService,
          voiceService: voiceService,
        );

        // Iniciar navegación automáticamente
        bloc.add(NavigationStartRequested(
          destination: destination,
          destinationName: destinationName,
          sesionGrupalId: sesionGrupalId,
        ));

        return bloc;
      },
      child: _NavigationView(
        destination: destination,
        destinationName: destinationName,
      ),
    );
  }
}

class _NavigationView extends StatefulWidget {
  final LatLng destination;
  final String? destinationName;

  const _NavigationView({
    required this.destination,
    this.destinationName,
  });

  @override
  State<_NavigationView> createState() => _NavigationViewState();
}

class _NavigationViewState extends State<_NavigationView> {
  GoogleMapController? _mapController;

  Future<void> _centerOnCurrentLocation() async {
    if (_mapController == null) return;

    final state = context.read<NavigationBloc>().state;
    if (state.lastKnownLocation != null) {
      _mapController!.animateCamera(
        CameraUpdate.newLatLngZoom(state.lastKnownLocation!, 17),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocConsumer<NavigationBloc, NavigationState>(
        listener: (context, state) {
          if (state.errorMessage != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.errorMessage!)),
            );
            context.read<NavigationBloc>().add(const NavigationErrorCleared());
          }

          if (state.routeSaved) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Ruta guardada correctamente'),
                backgroundColor: Colors.green,
              ),
            );
            Navigator.pop(context);
          }
        },
        builder: (context, state) {
          // Mostrar estado de carga
          if (state.isCalculating && state.currentSession == null) {
            return _buildLoadingScreen();
          }

          // Mostrar error
          if (state.errorMessage != null && state.currentSession == null) {
            return _buildErrorScreen(state.errorMessage!);
          }

          // Mostrar pantalla de navegación completada
          if (state.isCompleted) {
            return _buildCompletedScreen(state);
          }

          // Mostrar mapa con navegación
          return Stack(
            children: [
              _NavigationMap(
                onMapCreated: (controller) {
                  _mapController = controller;
                },
              ),
              NavigationPanel(
                onCenterLocation: _centerOnCurrentLocation,
              ),
              const NavigationControls(),

              // Indicador de estado pausado
              if (state.isPaused)
                Positioned(
                  top: MediaQuery.of(context).padding.top + 80,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.orange,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.pause, color: Colors.white, size: 16),
                          SizedBox(width: 8),
                          Text(
                            'Navegación pausada',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildLoadingScreen() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 24),
          Text(
            'Calculando ruta...',
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey[700],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorScreen(String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline,
              size: 64,
              color: Colors.red,
            ),
            const SizedBox(height: 16),
            const Text(
              'Error al iniciar navegación',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              error,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[700]),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Volver'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompletedScreen(NavigationState state) {
    return Stack(
      children: [
        // Mapa de fondo con la ruta completada
        _NavigationMap(
          onMapCreated: (controller) {
            _mapController = controller;
          },
        ),

        // Overlay oscuro
        Container(
          color: Colors.black.withOpacity(0.3),
        ),

        // Bottom sheet de resumen
        Align(
          alignment: Alignment.bottomCenter,
          child: NavigationSummaryBottomSheet(
            session: state.currentSession!,
            onClose: () {
              Navigator.pop(context);
            },
            onSave: () async {
              final result = await _showSaveRouteDialog(context);
              if (result != null && mounted) {
                context.read<NavigationBloc>().add(NavigationSaveRouteRequested(
                  routeName: result['nombre']!,
                  routeDescription: result['descripcion'],
                ));
              }
            },
          ),
        ),
      ],
    );
  }

  Future<Map<String, String>?> _showSaveRouteDialog(
      BuildContext context) async {
    final TextEditingController nombreController = TextEditingController();
    final TextEditingController descripcionController = TextEditingController();

    return showDialog<Map<String, String>>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Guardar Ruta'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nombreController,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: "Nombre*",
                  hintText: "Dale un nombre a tu ruta",
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: descripcionController,
                decoration: const InputDecoration(
                  labelText: "Descripción (Opcional)",
                  hintText: "Añade detalles si quieres...",
                ),
                maxLines: 2,
              ),
            ],
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('Cancelar'),
              onPressed: () => Navigator.pop(dialogContext),
            ),
            ElevatedButton(
              child: const Text('Guardar'),
              onPressed: () {
                final nombre = nombreController.text.trim();
                final descripcion = descripcionController.text.trim();
                if (nombre.isNotEmpty) {
                  Navigator.pop(dialogContext, {
                    'nombre': nombre,
                    'descripcion': descripcion,
                  });
                } else {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(
                      content: Text("El nombre no puede estar vacío."),
                      backgroundColor: Colors.redAccent,
                    ),
                  );
                }
              },
            ),
          ],
        );
      },
    );
  }
}

// ========================================
// WIDGET INTERNO DEL MAPA
// ========================================

class _NavigationMap extends StatelessWidget {
  final void Function(GoogleMapController)? onMapCreated;

  const _NavigationMap({this.onMapCreated});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<NavigationBloc, NavigationState>(
      builder: (context, state) {
        if (state.currentSession == null) {
          return const Center(child: CircularProgressIndicator());
        }

        final session = state.currentSession!;

        return GoogleMap(
          initialCameraPosition: CameraPosition(
            target: session.origin,
            zoom: 16,
          ),
          myLocationEnabled: true,
          myLocationButtonEnabled: false,
          compassEnabled: true,
          mapToolbarEnabled: false,
          zoomControlsEnabled: false,
          onMapCreated: onMapCreated,
          markers: {
            // Marcador de destino
            Marker(
              markerId: const MarkerId('destination'),
              position: session.destination,
              icon: BitmapDescriptor.defaultMarkerWithHue(
                BitmapDescriptor.hueRed,
              ),
              infoWindow: InfoWindow(
                title: session.destinationName ?? 'Destino',
              ),
            ),
          },
          polylines: {
            // Polyline de la ruta
            Polyline(
              polylineId: const PolylineId('route'),
              points: session.completePolyline,
              color: Colors.blue,
              width: 6,
              startCap: Cap.roundCap,
              endCap: Cap.roundCap,
            ),
          },
        );
      },
    );
  }
}
