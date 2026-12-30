import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'core/environment/environment.dart';
import 'core/services/supabase_service.dart';

/// Application entry point for Helpster Care.
///
/// Responsibilities:
/// - Ensure Flutter bindings are ready.
/// - Load environment configuration.
/// - Initialize Supabase when environment credentials are provided.
/// - Initialize the Riverpod [ProviderScope] container.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Environment.load();
  if (Environment.supabaseUrl.isNotEmpty &&
      Environment.supabaseAnonKey.isNotEmpty) {
    try {
      await SupabaseService.instance.init(
        supabaseUrl: Environment.supabaseUrl,
        supabaseAnonKey: Environment.supabaseAnonKey,
      );
    } catch (_) {
      // Fall back gracefully to offline-first mode if backend is unreachable.
    }
  }

  runApp(
    const ProviderScope(
      child: HelpsterCareApp(),
    ),
  );
}
