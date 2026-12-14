import 'features/ui/tema.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'features/login/core/app_theme.dart';
import 'features/login/core/supabase_config.dart';
import 'features/login/screens/auth_gate.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: SupabaseConfig.url,
    publishableKey: SupabaseConfig.anonKey,
  );
  runApp(
    MaterialApp(
      title: AppInfo.name,
      debugShowCheckedModeBanner: false,
      theme: temaKos(),
      home: const AuthGate(),
    ),
  );
}
