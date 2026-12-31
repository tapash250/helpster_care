/// PHI-safe, user-friendly error message formatting and log redaction.
///
/// Prevents raw stack traces, PostgreSQL schema errors, JWT tokens, email
/// addresses, or patient identifiers from leaking into UI banners or logs
/// (AGENTS.md §2 & Google Play User Data / Security standards).
library;

import 'package:supabase_flutter/supabase_flutter.dart';

/// Formats exceptions into concise, safe messages suitable for UI display.
abstract final class AppErrorFormatter {
  static final RegExp _jwtPattern = RegExp(
    r'eyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+',
  );
  static final RegExp _emailPattern = RegExp(
    r'[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}',
  );
  static final RegExp _patientIdPattern = RegExp(r'PAT-\d{4}-\d{6}');

  /// Redacts sensitive tokens, emails, and patient IDs from diagnostic strings.
  static String redact(String raw) {
    return raw
        .replaceAll(_jwtPattern, '[REDACTED_TOKEN]')
        .replaceAll(_emailPattern, '[REDACTED_EMAIL]')
        .replaceAll(_patientIdPattern, '[REDACTED_PATIENT_ID]');
  }

  /// Converts an arbitrary [error] into a clean user-facing message.
  static String toUserMessage(
    Object error, {
    String fallback = 'Something went wrong. Please try again.',
  }) {
    if (error is AuthException) {
      final msg = error.message.toLowerCase();
      if (msg.contains('invalid login') || msg.contains('invalid credentials')) {
        return 'Incorrect email or password. Please check your credentials.';
      }
      if (msg.contains('email not confirmed')) {
        return 'Please verify your email address before signing in.';
      }
      if (msg.contains('already registered') || msg.contains('already exists')) {
        return 'An account with this email already exists. Try signing in.';
      }
      if (msg.contains('rate limit') || msg.contains('too many')) {
        return 'Too many attempts. Please wait a moment and try again.';
      }
      if (msg.contains('network') || msg.contains('socket') || msg.contains('host')) {
        return 'Unable to reach the server. Check your internet connection or use Offline Workspace.';
      }
      return redact(error.message);
    }

    if (error is PostgrestException) {
      if (error.code == 'PGRST205' || error.code == '42P01') {
        return 'Cloud workspace schema is syncing. Using offline-first local storage.';
      }
      if (error.code == '42501' || error.code == 'PGRST301') {
        return 'You do not have permission to perform this action in the current hospital scope.';
      }
      return 'Unable to sync with the server right now. Changes remain saved locally.';
    }

    final raw = error.toString().toLowerCase();
    if (raw.contains('socketexception') ||
        raw.contains('clientexception') ||
        raw.contains('failed host lookup') ||
        raw.contains('timeout')) {
      return 'No internet connection or request timed out. Working in offline mode.';
    }
    if (raw.contains('not initialized') || raw.contains('stateerror')) {
      return 'Cloud backend is offline. You can continue using Offline Workspace.';
    }

    return fallback;
  }
}
