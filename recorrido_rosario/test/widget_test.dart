import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:recorrido_rosario/config/env.dart';
import 'package:recorrido_rosario/app.dart'; // Aquí se importa el archivo app.dart

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Inicializa Supabase
  await Supabase.initialize(
    url: Env.supabaseUrl,
    publishableKey: Env.supabaseAnonKey,
  );

  // Usamos ProviderScope para Riverpod y llamamos a ViachaApp
  runApp(const ProviderScope(child: ViachaApp()));
}