class FraternityModel {
  final String id;
  final String eventId;
  final String name;
  final int number;
  final String? description;
  final String status; // 'pending', 'started', 'halfway', 'finished'
  final double? latitude;
  final double? longitude;
  final String? logoUrl;

  FraternityModel({
    required this.id,
    required this.eventId,
    required this.name,
    required this.number,
    this.description,
    required this.status,
    this.latitude,
    this.longitude,
    this.logoUrl,
  });

  // Convertimos el JSON de Supabase a nuestro modelo en Dart
  factory FraternityModel.fromJson(Map<String, dynamic> json) {
    return FraternityModel(
      id: json['id'] ?? '',
      eventId: json['event_id'] ?? '',
      name: json['name'] ?? 'Sin nombre',
      number: json['number'] ?? 0,
      description: json['description'],
      status: json['status'] ?? 'pending',
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      logoUrl: json['logo_url'] as String?,
    );
  }

  // De Dart a JSON (por si necesitamos enviar datos a Supabase)
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'event_id': eventId,
      'name': name,
      'number': number,
      'description': description,
      'status': status,
      'latitude': latitude,
      'longitude': longitude,
      'logo_url': logoUrl,
    };
  }
}