/// Centralized Supabase client.
///
/// Provides a single [SupabaseClient] instance initialized from environment
/// configuration. All Supabase operations go through this service — never
/// create raw clients (AGENTS.md §47, §167).
library;

import 'package:supabase_flutter/supabase_flutter.dart';

import '../environment/environment.dart';

/// Singleton wrapper around the Supabase client.
class SupabaseService {
  SupabaseService._();

  static final SupabaseService _instance = SupabaseService._();
  static SupabaseService get instance => _instance;

  SupabaseClient? _client;
  Future<bool>? _pendingInit;

  /// Whether the service has been initialized.
  bool get isInitialized => _client != null;

  /// The [SupabaseClient] instance. Throws if not initialized.
  SupabaseClient get client {
    if (_client == null) {
      throw StateError(
        'SupabaseService not initialized. Call init() before accessing client.',
      );
    }
    return _client!;
  }

  /// Initialize the Supabase connection.
  ///
  /// [supabaseUrl] and [supabaseAnonKey] come from environment configuration.
  Future<void> init({
    required String supabaseUrl,
    required String supabaseAnonKey,
  }) async {
    if (_client != null) return;
    await Supabase.initialize(
      url: supabaseUrl,
      publishableKey: supabaseAnonKey,
    );
    _client = Supabase.instance.client;
  }

  /// Ensures Supabase is initialized, lazily retrying initialization from
  /// [Environment] if cold-launch initialization timed out or failed earlier.
  Future<bool> ensureInitialized() async {
    if (_client != null) return true;
    final url = Environment.supabaseUrl.trim();
    final key = Environment.supabaseAnonKey.trim();
    if (url.isEmpty || key.isEmpty) return false;

    _pendingInit ??= () async {
      try {
        await init(supabaseUrl: url, supabaseAnonKey: key)
            .timeout(const Duration(seconds: 10));
        return _client != null;
      } catch (_) {
        // Check if Supabase.initialize succeeded internally before timeout.
        try {
          _client = Supabase.instance.client;
          return true;
        } catch (_) {
          return false;
        }
      } finally {
        _pendingInit = null;
      }
    }();
    return _pendingInit!;
  }

  /// Convenience accessor for the auth instance.
  GoTrueClient get auth => client.auth;

  /// Convenience accessor for the current user id (or null).
  String? get currentUserId => _client?.auth.currentUser?.id;

  /// Disconnect and clean up.
  Future<void> dispose() async {
    if (_client != null) {
      await _client!.dispose();
      _client = null;
    }
  }
}
