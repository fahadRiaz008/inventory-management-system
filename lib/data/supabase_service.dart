import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase wiring.
///
/// Run with real keys to leave demo mode:
///
/// ```bash
/// flutter run -d chrome \
///   --dart-define=SUPABASE_URL=https://<project>.supabase.co \
///   --dart-define=SUPABASE_ANON_KEY=<publishable-or-anon-key>
/// ```
///
/// Only the publishable/anon key is ever used in the app — never the
/// service-role key. Tables are prefixed `inv_` so this system can share one
/// Supabase project with the other management systems. Schema, RLS policies
/// and seed data live in `supabase/schema.sql`.
class SupabaseConfig {
  // Live project: inventory-management-system (bqeedwndrddpaqczriui).
  // Publishable key only — safe in client apps, RLS guards the data.
  static const url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://bqeedwndrddpaqczriui.supabase.co',
  );
  static const anonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_FxgXBuwXno8GNZz_-CP-4A_l_t_kjvX',
  );

  static bool get isConfigured => url.isNotEmpty && anonKey.isNotEmpty;
}

Future<bool> initialiseSupabase() async {
  if (!SupabaseConfig.isConfigured) return false;
  await Supabase.initialize(
    url: SupabaseConfig.url,
    anonKey: SupabaseConfig.anonKey,
  );
  return true;
}

/// Thin typed access to the inv_* tables. Used once Supabase keys are
/// provided; the UI runs on [InventoryStore] seed data until then.
class SupabaseInventoryService {
  SupabaseClient get _db => Supabase.instance.client;

  Future<List<Map<String, dynamic>>> fetchProducts() async {
    final rows = await _db
        .from('inv_products')
        .select('*, inv_categories(name), inv_suppliers(name)')
        .order('name');
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<List<Map<String, dynamic>>> fetchSuppliers() async {
    final rows = await _db.from('inv_suppliers').select().order('name');
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<List<Map<String, dynamic>>> fetchMovements({int limit = 100}) async {
    final rows = await _db
        .from('inv_stock_movements')
        .select('*, inv_products(name, sku)')
        .order('created_at', ascending: false)
        .limit(limit);
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<List<Map<String, dynamic>>> fetchCustomers() async {
    final rows = await _db.from('inv_customers').select().order('name');
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<List<Map<String, dynamic>>> fetchReturns() async {
    final rows = await _db
        .from('inv_returns')
        .select('*, inv_return_items(*), inv_customers(name)')
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<void> upsertCustomer(Map<String, dynamic> customer) =>
      _db.from('inv_customers').upsert(customer);

  Future<void> upsertProduct(Map<String, dynamic> product) =>
      _db.from('inv_products').upsert(product);

  Future<void> deleteProduct(String id) =>
      _db.from('inv_products').delete().eq('id', id);

  Future<void> insertMovement(Map<String, dynamic> movement) =>
      _db.from('inv_stock_movements').insert(movement);
}
