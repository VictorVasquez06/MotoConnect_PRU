import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../data/models/taller_model.dart';
import '../../blocs/talleres/talleres_bloc.dart';

class TallerDetailScreen extends StatefulWidget {
  final String tallerId;

  const TallerDetailScreen({super.key, required this.tallerId});

  @override
  State<TallerDetailScreen> createState() => _TallerDetailScreenState();
}

class _TallerDetailScreenState extends State<TallerDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TalleresBloc>().add(TallerDetailLoadRequested(widget.tallerId));
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalle del taller'),
      ),
      body: BlocBuilder<TalleresBloc, TalleresState>(
        builder: (context, state) {
          if (state.status == TalleresStatus.loading) {
            return const Center(child: CircularProgressIndicator());
          }

          final taller = state.selectedTaller;
          if (taller == null) {
            return const Center(child: Text('Taller no encontrado'));
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(taller),
                const SizedBox(height: 24),
                _buildContactInfo(taller),
                if (taller.schedule != null) ...[
                  const SizedBox(height: 24),
                  _buildSchedule(taller),
                ],
                if (taller.tieneUbicacion) ...[
                  const SizedBox(height: 24),
                  _buildLocation(taller),
                ],
                const SizedBox(height: 80),
              ],
            ),
          );
        },
      ),
      bottomSheet: _buildBottomActions(),
    );
  }

  Widget _buildHeader(TallerModel taller) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.secondaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.build,
                size: 36,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    taller.name,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  if (taller.address != null) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.location_on_outlined,
                          size: 16,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            taller.address!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                              fontSize: 13,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContactInfo(TallerModel taller) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Contacto',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            if (taller.phone != null)
              _buildContactItem(
                Icons.phone,
                taller.phone!,
                () => _makePhoneCall(taller.phone!),
              )
            else
              Text(
                'Sin teléfono registrado',
                style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildContactItem(IconData icon, String text, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Icon(icon, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(child: Text(text, style: const TextStyle(fontSize: 16))),
            const Icon(Icons.arrow_forward_ios, size: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildSchedule(TallerModel taller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Horario',
          style: Theme.of(context)
              .textTheme
              .titleLarge
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Card(
          elevation: 2,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Icon(
                  Icons.access_time,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    taller.schedule!,
                    style: const TextStyle(fontSize: 16),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLocation(TallerModel taller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Ubicación',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            TextButton.icon(
              onPressed: () {
                // TODO: Abrir en Google Maps
              },
              icon: const Icon(Icons.directions),
              label: const Text('Cómo llegar'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Card(
          elevation: 2,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Icon(
                  Icons.location_on,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    taller.address ?? 'Coordenadas: ${taller.latitude}, ${taller.longitude}',
                    style: const TextStyle(fontSize: 16),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBottomActions() {
    return BlocBuilder<TalleresBloc, TalleresState>(
      builder: (context, state) {
        final taller = state.selectedTaller;
        if (taller == null) return const SizedBox.shrink();

        return Container(
          padding: const EdgeInsets.all(16.0),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 10,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: SafeArea(
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _showAppointmentDialog(),
                    icon: const Icon(Icons.calendar_today),
                    label: const Text(
                      'Agendar cita',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                if (taller.phone != null) ...[
                  const SizedBox(width: 12),
                  IconButton(
                    onPressed: () => _makePhoneCall(taller.phone!),
                    icon: const Icon(Icons.phone),
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.all(16),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  void _makePhoneCall(String phone) {
    // TODO: Implementar llamada telefónica
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Llamando a $phone')));
  }

  void _showAppointmentDialog() {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Agendar cita'),
        content: const Text(
          'Esta función estará disponible próximamente. '
          'Por ahora, puedes llamar directamente al taller.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('CERRAR'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              final taller =
                  context.read<TalleresBloc>().state.selectedTaller;
              if (taller?.phone != null) {
                _makePhoneCall(taller!.phone!);
              }
            },
            child: const Text('LLAMAR'),
          ),
        ],
      ),
    );
  }
}
