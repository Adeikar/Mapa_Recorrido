import 'package:flutter_riverpod/flutter_riverpod.dart';

final followedFraternitiesProvider = StateProvider<Set<String>>(
  (ref) => <String>{},
);

final publicNotificationsEnabledProvider = StateProvider<bool>((ref) => true);
