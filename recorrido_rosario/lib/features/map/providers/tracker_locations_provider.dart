import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import 'map_providers.dart';

const trackerLocationMaxAge = Duration(minutes: 2);
const _futureClockTolerance = Duration(seconds: 30);
const _locationExpiryCheckInterval = Duration(seconds: 15);

final trackerLocationsProvider = StreamProvider<List<TrackerLocation>>((ref) {
  final client = ref.watch(supabaseClientProvider);
  final controller = StreamController<List<TrackerLocation>>();
  List<Map<String, dynamic>> latestRows = const [];

  void emitFreshLocations() {
    if (controller.isClosed) return;
    controller.add(
      parseFreshTrackerLocations(latestRows, now: DateTime.now().toUtc()),
    );
  }

  final subscription = client
      .from('locations')
      .stream(primaryKey: ['id'])
      .order('updated_at', ascending: false)
      .listen(
        (rows) {
          latestRows = rows;
          emitFreshLocations();
        },
        onError: (Object error, StackTrace stackTrace) {
          if (!controller.isClosed) controller.addError(error, stackTrace);
        },
      );
  final expiryTimer = Timer.periodic(
    _locationExpiryCheckInterval,
    (_) => emitFreshLocations(),
  );

  ref.onDispose(() {
    expiryTimer.cancel();
    unawaited(subscription.cancel());
    unawaited(controller.close());
  });

  return controller.stream;
});

List<TrackerLocation> parseFreshTrackerLocations(
  Iterable<Map<String, dynamic>> rows, {
  required DateTime now,
}) {
  final locations = <TrackerLocation>[];
  final utcNow = now.toUtc();

  for (final row in rows) {
    final trackerId = row['tracker_id'];
    final fraternityId = row['fraternity_id'];
    final latitude = row['latitude'];
    final longitude = row['longitude'];
    final updatedAt = DateTime.tryParse(row['updated_at']?.toString() ?? '');

    if (trackerId == null ||
        fraternityId is! String ||
        latitude is! num ||
        longitude is! num ||
        updatedAt == null) {
      continue;
    }

    final utcUpdatedAt = updatedAt.toUtc();
    final age = utcNow.difference(utcUpdatedAt);
    if (age > trackerLocationMaxAge ||
        utcUpdatedAt.isAfter(utcNow.add(_futureClockTolerance))) {
      continue;
    }

    locations.add(
      TrackerLocation(
        trackerId: trackerId.toString(),
        fraternityId: fraternityId,
        point: LatLng(latitude.toDouble(), longitude.toDouble()),
        updatedAt: utcUpdatedAt,
      ),
    );
  }

  locations.sort((left, right) {
    return right.updatedAt!.compareTo(left.updatedAt!);
  });
  return locations;
}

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
