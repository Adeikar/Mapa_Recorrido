import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import 'map_providers.dart';

final trackerLocationsProvider = StreamProvider<List<TrackerLocation>>((ref) {
  final client = ref.watch(supabaseClientProvider);

  return client
      .from('locations')
      .stream(primaryKey: ['id'])
      .order('updated_at', ascending: false)
      .map((rows) {
        return rows
            .where(
              (row) =>
                  row['tracker_id'] != null &&
                  row['fraternity_id'] is String &&
                  row['latitude'] is num &&
                  row['longitude'] is num,
            )
            .map(
              (row) => TrackerLocation(
                trackerId: row['tracker_id'].toString(),
                fraternityId: row['fraternity_id'] as String,
                point: LatLng(
                  (row['latitude'] as num).toDouble(),
                  (row['longitude'] as num).toDouble(),
                ),
                updatedAt: DateTime.tryParse(
                  row['updated_at']?.toString() ?? '',
                ),
              ),
            )
            .toList()
          ..sort((left, right) {
            final leftTime =
                left.updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
            final rightTime =
                right.updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
            return rightTime.compareTo(leftTime);
          });
      });
});

class TrackerLocation {
  const TrackerLocation({
    required this.trackerId,
    required this.fraternityId,
    required this.point,
    required this.updatedAt,
  });

  final String trackerId;
  final String fraternityId;
  final LatLng point;
  final DateTime? updatedAt;
}
