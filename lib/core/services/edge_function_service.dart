/// Typed Supabase Edge Function caller enforcing the standard API envelope
/// `{success, data, message, error}` (AGENTS.md §2 & §6).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'providers.dart';
import 'supabase_service.dart';

/// Standard response envelope returned by every Helpster Care Edge Function.
class EdgeFunctionResult<T> {
  const EdgeFunctionResult({
    required this.success,
    this.data,
    this.message = '',
    this.errorCode,
  });

  final bool success;
  final T? data;
  final String message;
  final String? errorCode;
}

/// Centralized Edge Function gateway used exclusively by remote datasources/repositories.
class EdgeFunctionService {
  const EdgeFunctionService({required SupabaseService supabaseService})
    : _supabaseService = supabaseService;

  final SupabaseService _supabaseService;

  bool get isRemoteReady => _supabaseService.isInitialized;

  Future<EdgeFunctionResult<Map<String, dynamic>>> invoke(
    String functionName, {
    required Map<String, dynamic> body,
    String deviceId = 'flutter-client',
  }) async {
    if (!_supabaseService.isInitialized) {
      return const EdgeFunctionResult<Map<String, dynamic>>(
        success: false,
        errorCode: 'OFFLINE_QUEUED',
        message: 'Backend not initialized; queued for local offline replay.',
      );
    }

    try {
      final response = await _supabaseService.client.functions.invoke(
        functionName,
        body: body,
        headers: <String, String>{'x-device-id': deviceId},
      );
      final raw = response.data;
      if (raw is Map<String, dynamic>) {
        final success = raw['success'] == true;
        final data = raw['data'];
        final err = raw['error'];
        return EdgeFunctionResult<Map<String, dynamic>>(
          success: success,
          data: data is Map<String, dynamic> ? data : null,
          message: raw['message']?.toString() ?? '',
          errorCode: err is Map<String, dynamic>
              ? err['code']?.toString()
              : null,
        );
      }
      return const EdgeFunctionResult<Map<String, dynamic>>(
        success: false,
        errorCode: 'MALFORMED_RESPONSE',
        message: 'Unexpected response payload from Edge Function.',
      );
    } catch (_) {
      return const EdgeFunctionResult<Map<String, dynamic>>(
        success: false,
        errorCode: 'NETWORK_ERROR',
        message: 'Network unavailable; operation saved to offline sync queue.',
      );
    }
  }
}

/// Riverpod provider for [EdgeFunctionService].
final edgeFunctionServiceProvider = Provider<EdgeFunctionService>((ref) {
  final supabase = ref.watch(supabaseServiceProvider);
  return EdgeFunctionService(supabaseService: supabase);
});
