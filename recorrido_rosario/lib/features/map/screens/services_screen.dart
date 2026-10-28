import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ServiceItem {
  final String title;
  final String category;
  final String description;
  final IconData icon;
  final Color color;

  ServiceItem({
    required this.title,
    required this.category,
    required this.description,
    required this.icon,
    required this.color,
  });
}

final servicesProvider = Provider<List<ServiceItem>>((ref) {
  return [
    ServiceItem(
      title: 'Puesto de Atención Médica',
      category: 'Salud',
      description: 'Atención de primeros auxilios y ambulancia disponible.',
      icon: Icons.local_hospital,
      color: const Color(0xFF34D399),
    ),
    ServiceItem(
      title: 'Seguridad Policial',
      category: 'Seguridad',
      description: 'Control de orden público y asistencia al ciudadano.',
      icon: Icons.security,
      color: const Color(0xFF00E5FF),
    ),
    ServiceItem(
      title: 'Baños Públicos Habilitados',
      category: 'Servicios',
      description:
          'Sanitarios móviles ubicados a lo largo del recorrido principal.',
      icon: Icons.wc,
      color: const Color(0xFFA3E635),
    ),
    ServiceItem(
      title: 'Punto de Informaciones',
      category: 'Ayuda',
      description: 'Extravío de objetos, niños perdidos y cronograma oficial.',
      icon: Icons.info_outline,
      color: const Color(0xFF5EEAD4),
    ),
  ];
});

class ServicesScreen extends ConsumerWidget {
  const ServicesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final services = ref.watch(servicesProvider);

    return Scaffold(
      backgroundColor: const Color(0xFF111622),
      appBar: AppBar(
        title: const Text(
          'Servicios de Emergencia',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF1E2538),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: services.length,
        itemBuilder: (context, index) {
          final service = services[index];
          return Card(
            margin: const EdgeInsets.only(bottom: 14),
            color: const Color(0xFF1E2538),
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  // Icono representativo del servicio con fondo de color
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: service.color.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(service.icon, color: service.color, size: 28),
                  ),
                  const SizedBox(width: 16),

                  // Detalles del servicio
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              service.title,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: service.color.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            service.category,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: service.color,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          service.description,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
