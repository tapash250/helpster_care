/// Authentication service wrapping Supabase Auth & Android BiometricPrompt.
///
/// All auth operations (sign in, sign up, sign out, sign out all devices,
/// session management, account deletion, biometric verification) are
/// centralized here. Widgets never call Supabase Auth directly
/// (AGENTS.md §46–§48).
library;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_error_formatter.dart';
import 'providers.dart';
import 'supabase_service.dart';

/// Display convenience getters for Supabase [User] metadata.
extension SupabaseUserDisplayX on User {
  String get fullName =>
      (userMetadata?['full_name'] as String?) ??
      (userMetadata?['name'] as String?) ??
      email ??
      'User';

  String? get profilePhone =>
      (userMetadata?['phone'] as String?) ?? phone;

  DateTime? get lastLogin =>
      lastSignInAt != null ? DateTime.tryParse(lastSignInAt!) : null;
}

/// Authentication states exposed to the UI layer.
sealed class AuthState {
  const AuthState();

  /// Initial (loading) state.
  const factory AuthState.initial() = _AuthInitial;

  /// User is authenticated.
  const factory AuthState.authenticated(User user) = _AuthAuthenticated;

  /// No active session.
  const factory AuthState.unauthenticated() = _AuthUnauthenticated;

  /// An error occurred during authentication.
  const factory AuthState.error(String message) = _AuthError;
}

class _AuthInitial extends AuthState {
  const _AuthInitial();
}

class _AuthAuthenticated extends AuthState {
  const _AuthAuthenticated(this.user);
  final User user;
}

class _AuthUnauthenticated extends AuthState {
  const _AuthUnauthenticated();
}

class _AuthError extends AuthState {
  const _AuthError(this.message);
  final String message;
}

/// Outcome of an in-app account & associated data deletion request.
class AccountDeletionResult {
  const AccountDeletionResult({
    required this.success,
    required this.message,
    this.remoteDeleted = false,
  });

  final bool success;
  final String message;
  final bool remoteDeleted;
}

/// Service for authentication, session security, biometrics, and account deletion.
class AuthService {
  AuthService({
    required SupabaseService supabase,
    FlutterSecureStorage? secureStorage,
    LocalAuthentication? localAuth,
  }) : _supabase = supabase,
       _secureStorage = secureStorage ?? const FlutterSecureStorage(),
       _localAuth = localAuth ?? LocalAuthentication();

  final SupabaseService _supabase;
  final FlutterSecureStorage _secureStorage;
  final LocalAuthentication _localAuth;

  bool get isBackendReady => _supabase.isInitialized;

  GoTrueClient? get _authOrNull =>
      _supabase.isInitialized ? _supabase.auth : null;

  /// Stream of auth state changes for Riverpod providers.
  /// Safe to listen to even when offline / uninitialized.
  Stream<AuthState> get authStateChanges {
    final auth = _authOrNull;
    if (auth == null) {
      return Stream<AuthState>.value(const AuthState.unauthenticated());
    }
    return auth.onAuthStateChange.map((event) {
      if (event.session?.user != null) {
        return AuthState.authenticated(event.session!.user);
      }
      return const AuthState.unauthenticated();
    });
  }

  /// Current session user, or `null` when signed out / offline.
  User? get currentUser => _authOrNull?.currentUser;

  /// Current session, or `null` when signed out / offline.
  Session? get currentSession => _authOrNull?.currentSession;

  /// Whether the active JWT session has expired.
  bool get isSessionExpired {
    final session = currentSession;
    if (session == null) return false;
    return session.isExpired;
  }

  /// Sign in with email and password.
  Future<AuthResponse> signInWithEmail({
    required String email,
    required String password,
  }) {
    final auth = _authOrNull;
    if (auth == null) {
      throw const AuthException(
        'Cloud sign-in is offline. Continue in Offline Workspace or check your connection.',
      );
    }
    return auth.signInWithPassword(email: email, password: password);
  }

  /// Sign up with email and password.
  Future<AuthResponse> signUpWithEmail({
    required String email,
    required String password,
    Map<String, dynamic>? data,
  }) {
    final auth = _authOrNull;
    if (auth == null) {
      throw const AuthException(
        'Account registration requires an active internet connection.',
      );
    }
    return auth.signUp(
      email: email,
      password: password,
      data: data,
    );
  }

  /// Sign out the current device session and wipe local secure cache.
  Future<void> signOut() async {
    try {
      await _authOrNull?.signOut(scope: SignOutScope.local);
    } catch (_) {
      // Ensure local credentials are wiped even if network signOut fails.
    }
    await _clearLocalAuthStorage();
  }

  /// Sign out across all active devices (global session revocation).
  Future<void> signOutAllDevices() async {
    try {
      await _authOrNull?.signOut(scope: SignOutScope.global);
    } catch (_) {
      await _authOrNull?.signOut(scope: SignOutScope.local);
    }
    await _clearLocalAuthStorage();
  }

  /// Send password reset email.
  Future<void> resetPassword(String email) async {
    final auth = _authOrNull;
    if (auth == null) {
      throw const AuthException(
        'Password reset requires an active internet connection.',
      );
    }
    await auth.resetPasswordForEmail(email);
  }

  /// Update user profile attributes.
  Future<UserResponse?> updateUser(UserAttributes attributes) async {
    final auth = _authOrNull;
    if (auth == null || auth.currentUser == null) {
      return null;
    }
    return auth.updateUser(attributes);
  }

  /// Requests full account & associated data deletion per Google Play
  /// User Data Policy (in-app deletion path).
  ///
  /// Invokes the `delete-account` Supabase Edge Function when a live session
  /// is active, clears all local secure storage, and signs out cleanly.
  Future<AccountDeletionResult> requestAccountDeletion({
    String? reason,
  }) async {
    var remoteDeleted = false;
    final hasLiveUser = _supabase.isInitialized && currentUser != null;

    if (hasLiveUser) {
      try {
        final response = await _supabase.client.functions.invoke(
          'delete-account',
          body: <String, dynamic>{
            'confirmed': true,
            if (reason != null && reason.trim().isNotEmpty)
              'reason': reason.trim(),
          },
        );
        if (response.status >= 200 && response.status < 300) {
          remoteDeleted = true;
        }
      } catch (e) {
        // Still wipe local credentials/session and inform user if server deletion
        // needs completion via the web deletion portal.
        await signOut();
        return AccountDeletionResult(
          success: true,
          remoteDeleted: false,
          message:
              'Local account data and session cleared. ${AppErrorFormatter.toUserMessage(e, fallback: 'If your cloud account was not reached, complete deletion via our web deletion portal.')}',
        );
      }
    }

    await signOutAllDevices();
    return AccountDeletionResult(
      success: true,
      remoteDeleted: remoteDeleted,
      message: remoteDeleted
          ? 'Your account and associated personal data have been permanently deleted.'
          : 'All local session data and cached workspace preferences have been erased.',
    );
  }

  /// Checks whether device biometric authentication is available.
  Future<bool> isBiometricAvailable() async {
    if (kIsWeb) return false;
    try {
      final canCheck = await _localAuth.canCheckBiometrics;
      final isSupported = await _localAuth.isDeviceSupported();
      return canCheck || isSupported;
    } catch (_) {
      return false;
    }
  }

  /// Prompts the user for biometric / device credential confirmation.
  Future<bool> authenticateWithBiometrics({
    String reason = 'Verify your identity to unlock Helpster Care',
  }) async {
    if (kIsWeb) return false;
    try {
      final available = await isBiometricAvailable();
      if (!available) return false;
      return await _localAuth.authenticate(
        localizedReason: reason,
      );
    } catch (_) {
      return false;
    }
  }

  Future<void> _clearLocalAuthStorage() async {
    if (kIsWeb) return;
    try {
      await _secureStorage.deleteAll();
    } catch (_) {
      // Ignore secure storage errors in headless test environments.
    }
  }
}

/// Riverpod provider for AuthService.
final authServiceProvider = Provider<AuthService>((ref) {
  final supabase = ref.watch(supabaseServiceProvider);
  return AuthService(supabase: supabase);
});

/// Riverpod provider that streams auth state changes.
final authStateProvider = StreamProvider<AuthState>((ref) {
  final authService = ref.watch(authServiceProvider);
  return authService.authStateChanges;
});

/// Provider for the current authenticated user (nullable & offline-safe).
final currentUserProvider = Provider<User?>((ref) {
  // Watch authStateProvider so UI rebuilds when auth session changes.
  ref.watch(authStateProvider);
  final authService = ref.watch(authServiceProvider);
  return authService.currentUser;
});
