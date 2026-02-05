/// Panel de Navegación Turn-by-Turn - Estilo Google Maps
///
/// Diseño minimalista con:
/// - Panel superior compacto: instrucción actual + siguiente paso
/// - Panel inferior: tiempo, distancia, hora de llegada
library;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../blocs/routes/navigation/navigation_bloc.dart';

class NavigationPanel extends StatelessWidget {
  final Future<void> Function()? onCenterLocation;

  const NavigationPanel({
    super.key,
    this.onCenterLocation,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<NavigationBloc, NavigationState>(
      builder: (context, state) {
        if (state.currentStep == null) {
          return const SizedBox.shrink();
        }

        return Stack(
          children: [
            // Panel superior compacto con instrucciones
            _buildTopPanel(context, state),

            // Panel inferior con tiempo y distancia
            _buildBottomPanel(context, state),
          ],
        );
      },
    );
  }

  Widget _buildTopPanel(BuildContext context, NavigationState state) {
    return Positioned(
      top: MediaQuery.of(context).padding.top + 16,
      left: 16,
      right: 80,
      child: Card(
        color: Colors.teal[700],
        elevation: 6,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Instrucción actual
              Row(
                children: [
                  Icon(
                    state.currentStep!.maneuverIcon,
                    size: 32,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          state.currentStep!.instruction,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              // Siguiente paso
              if (state.nextStep != null) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      state.nextStep!.maneuverIcon,
                      size: 20,
                      color: Colors.white70,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Luego ${state.nextStep!.instruction}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.white70,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomPanel(BuildContext context, NavigationState state) {
    final session = state.currentSession;
    if (session == null) return const SizedBox.shrink();

    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: Container(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 16,
          bottom: MediaQuery.of(context).padding.bottom + 16,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            // Tiempo restante
            _buildInfoItem(
              icon: Icons.access_time,
              value: session.remainingDurationText,
              label: 'Tiempo',
            ),

            // Distancia restante
            _buildInfoItem(
              icon: Icons.straighten,
              value: session.remainingDistanceText,
              label: 'Distancia',
            ),

            // Hora de llegada
            _buildInfoItem(
              icon: Icons.flag,
              value: state.etaFormatted ?? '--:--',
              label: 'Llegada',
            ),

            // Botón centrar ubicación
            if (onCenterLocation != null)
              IconButton(
                icon: const Icon(Icons.my_location),
                onPressed: onCenterLocation,
                tooltip: 'Centrar en mi ubicación',
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoItem({
    required IconData icon,
    required String value,
    required String label,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 24, color: Colors.teal[700]),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }
}
