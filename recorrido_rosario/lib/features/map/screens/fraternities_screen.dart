import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:recorrido_rosario/features/fraternities/providers/fraternities_provider.dart';
import '../../../data/models/fraternity_model.dart';

class FraternitiesScreen extends ConsumerWidget {
  final ValueChanged<FraternityModel> onViewOnMap;

  const FraternitiesScreen({super.key, required this.onViewOnMap});

  String _statusLabel(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return 'Pendiente de inicio';
      case 'started':
        return 'En recorrido';
      case 'halfway':
        return 'Por llegar al palco';
      case 'finished':
        return 'Recorrido terminado';
      default:
        return status;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const Color primaryEmerald = Color(0xFF00875A);
    final fraternitiesAsync = ref.watch(fraternitiesProvider);

    return Scaffold(
      backgroundColor: const Color(0xFF111622),
      appBar: AppBar(
        title: const Text(
          'Fraternidades',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF1E2538),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: fraternitiesAsync.when(
        data: (fraternities) {
          if (fraternities.isEmpty) {
            return const Center(
              child: Text(
                'No hay fraternidades registradas.',
                style: TextStyle(color: Colors.white70, fontSize: 16),
              ),
            );
          }
          final sortedFraternities = [...fraternities]
            ..sort((a, b) => a.number.compareTo(b.number));

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: sortedFraternities.length,
            itemBuilder: (context, index) {
              final fraternity = sortedFraternities[index];
              return _buildFraternityCardItem(context, fraternity, onViewOnMap);
            },
          );
        },
        loading: () => const Center(
          child: CircularProgressIndicator(color: primaryEmerald),
        ),

        error: (error, stack) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Text(
              'Error al cargar las fraternidades: \n$error',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.redAccent),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFraternityCardItem(
    BuildContext context,
    FraternityModel fraternity,
    ValueChanged<FraternityModel> onViewOnMap,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      color: const Color(0xFF1E2538),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            // Círculo con el número de orden
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: const Color(0xFF34D399).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text(
                  '${fraternity.number}',
                  style: const TextStyle(
                    color: Color(0xFF34D399),
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),

            // Información principal de la fraternidad
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    fraternity.name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    fraternity.description ?? 'Sin descripción disponible',
                    style: const TextStyle(fontSize: 12, color: Colors.white70),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),

                  // Indicador de Estado
                  Row(
                    children: [
                      const Icon(
                        Icons.circle,
                        size: 8,
                        color: Color(0xFF34D399),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Estado: ${_statusLabel(fraternity.status)}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF34D399),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            IconButton(
              icon: const Icon(
                Icons.arrow_forward_ios,
                size: 16,
                color: Colors.white70,
              ),
              onPressed: () {
                final isFinished =
                    fraternity.status.toLowerCase() == 'finished';
                final hasLocation =
                    fraternity.latitude != null && fraternity.longitude != null;

                showDialog<void>(
                  context: context,
                  builder: (dialogContext) {
                    return AlertDialog(
                      //azul
                      backgroundColor: const Color(0xE61E2538),
                      surfaceTintColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.12),
                        ),
                      ),
                      title: Text(fraternity.name),
                      content: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            fraternity.description?.isNotEmpty == true
                                ? fraternity.description!
                                : 'Sin descripcion disponible',
                            style: const TextStyle(color: Colors.white70),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Estado: ${_statusLabel(fraternity.status)}',
                            style: const TextStyle(
                              color: Color(0xFF34D399),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(dialogContext).pop(),
                          child: const Text('Cerrar'),
                        ),
                        ElevatedButton.icon(
                          // Se deshabilita si terminó o no hay ubicación guardada.
                          onPressed: isFinished || !hasLocation
                              ? null
                              : () {
                                  Navigator.of(dialogContext).pop();
                                  onViewOnMap(fraternity);
                                },
                          icon: const Icon(Icons.map_outlined),
                          label: Text(
                            isFinished
                                ? 'Recorrido finalizado'
                                : hasLocation
                                ? 'Ver en el mapa'
                                : 'Ubicación no disponible',
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF00B8D4),
                            foregroundColor: Colors.white,
                            disabledBackgroundColor: Colors.white12,
                            disabledForegroundColor: Colors.white54,
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
