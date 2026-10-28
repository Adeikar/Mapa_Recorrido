import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:recorrido_rosario/features/fraternities/providers/fraternities_provider.dart';
import '../../../data/models/fraternity_model.dart';

class FraternitiesScreen extends ConsumerWidget {
  const FraternitiesScreen({super.key});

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
              return _buildFraternityCardItem(context, fraternity);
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
                        'Estado: ${fraternity.status}',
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
              onPressed: () {},
            ),
          ],
        ),
      ),
    );
  }
}
