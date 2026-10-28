import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:recorrido_rosario/data/models/fraternity_model.dart';

final supabaseProvider = Provider((ref) => Supabase.instance.client);

final fraternitiesProvider = FutureProvider<List<FraternityModel>>((ref)async{
  final supabase = ref.watch(supabaseProvider);

  final response = await supabase
    .from('fraternities')
    .select()
    .order('number', ascending: true);

  final List<FraternityModel> fraternities = (response as List)
    .map((json) => FraternityModel.fromJson(json))
    .toList();

    return fraternities;
});