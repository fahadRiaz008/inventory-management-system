import 'package:flutter/material.dart';

import 'app.dart';
import 'data/inventory_store.dart';
import 'data/supabase_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Connects to Supabase when SUPABASE_URL / SUPABASE_ANON_KEY are provided
  // via --dart-define; otherwise the app runs in demo mode with seed data.
  await initialiseSupabase();
  runApp(InventoryApp(store: InventoryStore()));
}
