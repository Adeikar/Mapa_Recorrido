import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:recorrido_rosario/data/models/fraternity_model.dart';

final supabaseProvider = Provider((ref) => Supabase.instance.client);

final fraternitiesProvider = StreamProvider<List<FraternityModel>>((ref) {
  final supabase = ref.watch(supabaseProvider);

  return supabase
      .from('fraternities')
      .stream(primaryKey: ['id'])
      .eq('is_active', true)
      .order('number')
      .map(
        (rows) => rows
            .map((json) => FraternityModel.fromJson(json))
            .toList(growable: false),
      );
});
