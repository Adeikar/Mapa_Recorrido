import 'package:flutter_test/flutter_test.dart';
import 'package:recorrido_rosario/features/map/providers/tracker_locations_provider.dart';

void main() {
  group('parseFreshTrackerLocations', () {
    final now = DateTime.utc(2026, 11, 19, 20);

    test('keeps only valid locations updated within two minutes', () {
      final locations = parseFreshTrackerLocations([
        _row(updatedAt: now.subtract(const Duration(seconds: 30))),
        _row(
          trackerId: 'boundary-tracker',
          updatedAt: now.subtract(const Duration(minutes: 2)),
        ),
        _row(
          trackerId: 'stale-tracker',
          updatedAt: now.subtract(const Duration(minutes: 2, seconds: 1)),
        ),
        _row(trackerId: 'missing-time', updatedAt: null),
        _row(
          trackerId: 'future-tracker',
          updatedAt: now.add(const Duration(seconds: 31)),
        ),
      ], now: now);

      expect(locations.map((location) => location.trackerId), [
        'tracker-1',
        'boundary-tracker',
      ]);
      expect(locations.first.fraternityId, 'fraternity-1');
    });

    test('orders fresh locations from newest to oldest', () {
      final locations = parseFreshTrackerLocations([
        _row(
          trackerId: 'older',
          updatedAt: now.subtract(const Duration(seconds: 40)),
        ),
        _row(
          trackerId: 'newer',
          updatedAt: now.subtract(const Duration(seconds: 10)),
        ),
      ], now: now);

      expect(locations.map((location) => location.trackerId), [
        'newer',
        'older',
      ]);
    });
  });
}

Map<String, dynamic> _row({
  String trackerId = 'tracker-1',
  DateTime? updatedAt,
}) {
  return {
    'tracker_id': trackerId,
    'fraternity_id': 'fraternity-1',
    'latitude': -16.65,
    'longitude': -68.3,
    'updated_at': updatedAt?.toIso8601String(),
  };
}
