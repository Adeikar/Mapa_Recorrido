import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/map_route_provider.dart';

class ServicesScreen extends ConsumerStatefulWidget {
  const ServicesScreen({super.key, required this.onServiceSelected});

  final ValueChanged<MapServiceLocation> onServiceSelected;

  @override
  ConsumerState<ServicesScreen> createState() => _ServicesScreenState();
}

class _ServicesScreenState extends ConsumerState<ServicesScreen> {
  MapServiceCategory? _selectedCategory;

  @override
  Widget build(BuildContext context) {
    final mapDataAsync = ref.watch(mapRouteProvider);

    return Scaffold(
      backgroundColor: const Color(0xFF111622),
      appBar: AppBar(
        title: const Text(
          'Servicios',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF1E2538),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: mapDataAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'No se pudieron cargar los servicios: $error',
              style: const TextStyle(color: Colors.white),
              textAlign: TextAlign.center,
            ),
          ),
        ),
        data: (mapData) {
          final services = mapData.services
              .where(
                (service) =>
                    _selectedCategory == null ||
                    service.category == _selectedCategory,
              )
              .toList();

          return Column(
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                child: Row(
                  children: [
                    _buildFilterChip(label: 'Todos', category: null),
                    ...MapServiceCategory.values.map(
                      (category) => _buildFilterChip(
                        label: _categoryLabel(category),
                        category: category,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: services.isEmpty
                    ? const Center(
                        child: Text(
                          'No hay ubicaciones en esta categoría.',
                          style: TextStyle(color: Colors.white70),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: services.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final service = services[index];

                          return Card(
                            color: const Color(0xFF1E2538),
                            margin: EdgeInsets.zero,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              leading: Icon(
                                _categoryIcon(service.category),
                                color: _categoryColor(service.category),
                                size: 28,
                              ),
                              title: Text(
                                service.name,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Text(
                                '${_categoryLabel(service.category)}'
                                ' · ${service.point.latitude.toStringAsFixed(5)},'
                                ' ${service.point.longitude.toStringAsFixed(5)}',
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                              trailing: const Icon(
                                Icons.map_outlined,
                                color: Color(0xFF34D399),
                              ),
                              onTap: () => widget.onServiceSelected(service),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required MapServiceCategory? category,
  }) {
    final isSelected = _selectedCategory == category;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        selected: isSelected,
        showCheckmark: false,
        labelStyle: TextStyle(
          color: Colors.white,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
        backgroundColor: const Color(0xFF1E2538),
        selectedColor: const Color(0xFF34D399),
        side: BorderSide(
          color: isSelected ? const Color(0xFF34D399) : Colors.white24,
        ),
        onSelected: (_) {
          setState(() {
            _selectedCategory = category;
          });
        },
      ),
    );
  }

  String _categoryLabel(MapServiceCategory category) {
    return switch (category) {
      MapServiceCategory.police => 'Policía',
      MapServiceCategory.restroom => 'Baños',
      MapServiceCategory.medical => 'Atención médica',
      MapServiceCategory.food => 'Comida',
      MapServiceCategory.pharmacy => 'Farmacia',
      MapServiceCategory.transport => 'Transporte',
    };
  }

  IconData _categoryIcon(MapServiceCategory category) {
    return switch (category) {
      MapServiceCategory.police => Icons.local_police_rounded,
      MapServiceCategory.restroom => Icons.wc_rounded,
      MapServiceCategory.medical => Icons.medical_services_rounded,
      MapServiceCategory.food => Icons.restaurant_rounded,
      MapServiceCategory.pharmacy => Icons.local_pharmacy_rounded,
      MapServiceCategory.transport => Icons.directions_bus_rounded,
    };
  }

  Color _categoryColor(MapServiceCategory category) {
    return switch (category) {
      MapServiceCategory.police => const Color(0xFF3B82F6),
      MapServiceCategory.restroom => const Color(0xFF14B8A6),
      MapServiceCategory.medical => const Color(0xFFEF4444),
      MapServiceCategory.food => const Color(0xFFF97316),
      MapServiceCategory.pharmacy => const Color(0xFF8B5CF6),
      MapServiceCategory.transport => const Color(0xFFEAB308),
    };
  }
}
