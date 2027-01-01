/// Centralized, type-safe access to environment configuration.
///
/// Values originate from `.env` (development) or platform secrets
/// (staging/production). Secrets are NEVER hardcoded here (AGENTS.md §81, §167).
library;

import 'dart:io' show File, Platform;

import 'package:flutter/foundation.dart' show kIsWeb;

/// Environment configuration loaded from compile-time defines, platform env, or `.env`.
class Environment {
  const Environment._();

  static String _appEnv = const String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'development',
  );
  static String _supabaseUrl = const String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );
  static String _supabaseAnonKey = const String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );
  static String _powersyncUrl = const String.fromEnvironment(
    'POWERSYNC_URL',
    defaultValue: '',
  );
  static String _appName = const String.fromEnvironment(
    'APP_NAME',
    defaultValue: 'Helpster Care',
  );
  static String _defaultLocale = const String.fromEnvironment(
    'DEFAULT_LOCALE',
    defaultValue: 'en',
  );
  static int _sessionTimeoutMinutes = 30;

  /// The active environment: `development`, `staging`, or `production`.
  static String get appEnv => _appEnv;

  /// Whether the app is running in the production environment.
  static bool get isProduction => _appEnv == 'production';

  /// Supabase project URL.
  static String get supabaseUrl => _supabaseUrl;

  /// Supabase anonymous public key.
  static String get supabaseAnonKey => _supabaseAnonKey;

  /// PowerSync instance URL.
  static String get powersyncUrl => _powersyncUrl;

  /// Application display name.
  static String get appName => _appName;

  /// Default locale code.
  static String get defaultLocale => _defaultLocale;

  /// Session timeout in minutes.
  static int get sessionTimeoutMinutes => _sessionTimeoutMinutes;

  /// Loads environment configuration from `.env` or platform environment variables.
  ///
  /// Priority: Platform env vars > `.env` file > `--dart-define` > defaults.
  /// Safe on Web PWA (skips `dart:io` calls when `kIsWeb` is true).
  static Future<void> load() async {
    if (!kIsWeb) {
      // Try to load from .env file on native/desktop platforms.
      try {
        final envFile = File('.env');
        if (await envFile.exists()) {
          final lines = await envFile.readAsLines();
          for (final line in lines) {
            final trimmed = line.trim();
            if (trimmed.isEmpty || trimmed.startsWith('#')) continue;
            final eqIdx = trimmed.indexOf('=');
            if (eqIdx < 0) continue;
            final key = trimmed.substring(0, eqIdx).trim();
            final value = trimmed.substring(eqIdx + 1).trim();
            if (key == 'APP_ENV') _appEnv = value;
            if (key == 'SUPABASE_URL') _supabaseUrl = value;
            if (key == 'SUPABASE_ANON_KEY') _supabaseAnonKey = value;
            if (key == 'POWERSYNC_URL') _powersyncUrl = value;
            if (key == 'APP_NAME') _appName = value;
            if (key == 'DEFAULT_LOCALE') _defaultLocale = value;
            if (key == 'SESSION_TIMEOUT_MINUTES') {
              _sessionTimeoutMinutes = int.tryParse(value) ?? 30;
            }
          }
        }
      } catch (_) {
        // Ignore unreadable .env on mobile sandboxes.
      }

      // Platform environment variables override .env.
      try {
        _appEnv = Platform.environment['APP_ENV'] ?? _appEnv;
        _supabaseUrl = Platform.environment['SUPABASE_URL'] ?? _supabaseUrl;
        _supabaseAnonKey =
            Platform.environment['SUPABASE_ANON_KEY'] ?? _supabaseAnonKey;
        _powersyncUrl = Platform.environment['POWERSYNC_URL'] ?? _powersyncUrl;
      } catch (_) {
        // Platform environment unavailable on some runtimes.
      }
    }

    // Validate required keys in production.
    if (_appEnv == 'production') {
      assert(_supabaseUrl.isNotEmpty, 'SUPABASE_URL must be set in production');
      assert(
        _supabaseAnonKey.isNotEmpty,
        'SUPABASE_ANON_KEY must be set in production',
      );
    }
  }
}
