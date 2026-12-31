import 'dart:async';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'core/environment/environment.dart';
import 'core/services/app_error_formatter.dart';
import 'core/services/supabase_service.dart';

final Logger _appLogger = Logger('HelpsterCare');

/// Production entry point for Helpster Care v2.0.0.
///
/// Responsibilities:
/// - Initialize bindings and Android 15/16 edge-to-edge system chrome.
/// - Register PHI-redacting global Flutter & platform error handlers.
/// - Load environment configuration.
/// - Initialize Supabase with a bounded startup timeout so slow or offline
///   mobile networks never freeze cold launch.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Android 15/16 edge-to-edge system bars with readable status/nav icons.
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Colors.transparent,
    ),
  );

  // PHI-safe global error handling (never log raw patient data or tokens).
  Logger.root.level = kDebugMode ? Level.INFO : Level.WARNING;
  FlutterError.onError = (FlutterErrorDetails details) {
    final safeSummary = AppErrorFormatter.redact(details.exceptionAsString());
    _appLogger.severe('FlutterError: $safeSummary');
    if (kDebugMode) {
      FlutterError.presentError(details);
    }
  };
  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    final safeSummary = AppErrorFormatter.redact(error.toString());
    _appLogger.severe('Uncaught platform error: $safeSummary');
    return true;
  };

  await Environment.load();
  if (Environment.supabaseUrl.isNotEmpty &&
      Environment.supabaseAnonKey.isNotEmpty) {
    try {
      await SupabaseService.instance
          .init(
            supabaseUrl: Environment.supabaseUrl,
            supabaseAnonKey: Environment.supabaseAnonKey,
          )
          .timeout(const Duration(seconds: 4));
    } on TimeoutException {
      _appLogger.warning('Supabase init timed out; starting in offline-first mode.');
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
