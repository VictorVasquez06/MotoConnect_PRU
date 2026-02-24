/// Panel de Navegación Turn-by-Turn - Estilo Google Maps
///
/// Diseño minimalista con:
/// - Panel superior compacto: instrucción actual + siguiente paso
/// - Panel inferior: tiempo, distancia, hora de llegada
library;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../blocs/routes/navigation/navigation_bloc.dart';
import '../../../data/models/navigation_session.dart';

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

    final etaAmPm = _formatEtaWithAmPm(session);

    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: Container(
        padding: EdgeInsets.only(
          left: 16,
          right: 24,
          top: 12,
          bottom: MediaQuery.of(context).padding.bottom + 16,
        ),
        decoration: const BoxDecoration(
          color: Color(0xFF1A1A2E),
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag handle
            Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: Colors.grey[600],
                borderRadius: BorderRadius.circular(2),
              ),
            ),

            Row(
              children: [
                // Botón cancelar (X)
                GestureDetector(
                  onTap: () {
                    context
                        .read<NavigationBloc>()
                        .add(const NavigationEndRequested());
                  },
                  child: Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.grey[500]!,
                        width: 2,
                      ),
                    ),
                    child: const Icon(
                      Icons.close,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                ),

                const SizedBox(width: 20),

                // Información de navegación
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Tiempo restante (grande, prominente)
                      Text(
                        session.remainingDurationText,
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF4CAF93),
                        ),
                      ),
                      const SizedBox(height: 4),
                      // Distancia + ETA
                      Text(
                        '${session.remainingDistanceText}  •  $etaAmPm',
                        style: TextStyle(
                          fontSize: 15,
                          color: Colors.grey[400],
                        ),
                      ),
                    ],
                  ),
                ),

                // Botón centrar ubicación
                if (onCenterLocation != null)
                  GestureDetector(
                    onTap: onCenterLocation,
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.grey[800],
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.my_location,
                        color: Colors.grey[300],
                        size: 22,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Formatea la ETA con a.m./p.m.
  String _formatEtaWithAmPm(NavigationSession session) {
    final eta = session.estimatedArrivalTime;
    final hour = eta.hour;
    final minute = eta.minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'p.m.' : 'a.m.';
    final displayHour = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
    return '$displayHour:$minute $period';
  }
}
