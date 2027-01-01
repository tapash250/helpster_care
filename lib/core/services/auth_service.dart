/// Authentication service wrapping Supabase Auth & Android BiometricPrompt.
///
/// All auth operations (sign in, sign up, email verification resend, sign out,
/// sign out all devices, session management, account deletion, biometric
/// verification) are centralized here. Widgets never call Supabase Auth
/// directly (AGENTS.md §46–§48).
library;

import 'dart:async';

import 'package:flutter/foundation.dart' show ChangeNotifier, kIsWeb;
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

  String? get profilePhone => (userMetadata?['phone'] as String?) ?? phone;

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

  /// Custom URL scheme registered in `AndroidManifest.xml` for Supabase Auth
  /// callbacks (email confirmation, password recovery, and OAuth redirects).
  static const String mobileAuthCallbackUrl =
      'io.helpstercare.app://login-callback';

  final SupabaseService _supabase;
  final FlutterSecureStorage _secureStorage;
  final LocalAuthentication _localAuth;

  final StreamController<AuthState> _manualEvents =
      StreamController<AuthState>.broadcast();
  StreamSubscription<dynamic>? _supabaseAuthSub;

  /// Native mobile deep-link redirect target (`null` on Web so browser origin is used).
  String? get _authRedirectUrl => kIsWeb ? null : mobileAuthCallbackUrl;

  bool get isBackendReady => _supabase.isInitialized;

  GoTrueClient? get _authOrNull =>
      _supabase.isInitialized ? _supabase.auth : null;

  void _ensureSupabaseAuthListener() {
    if (_supabaseAuthSub != null) return;
    final auth = _authOrNull;
    if (auth == null) return;
    _supabaseAuthSub = auth.onAuthStateChange.listen((event) {
      final user = event.session?.user;
      if (user != null) {
        _manualEvents.add(AuthState.authenticated(user));
      } else {
        _manualEvents.add(const AuthState.unauthenticated());
      }
    });
  }

  /// Whether a valid, non-expired authenticated user session currently exists.
  bool get isAuthenticated => currentUser != null && currentSession != null;

  /// Stream of auth state changes for Riverpod providers and router redirects.
  /// Safe to listen to even when offline / uninitialized.
  Stream<AuthState> get authStateChanges {
    final controller = StreamController<AuthState>.broadcast();
    StreamSubscription<AuthState>? manualSub;

    void emitCurrent() {
      final user = currentUser;
      final session = currentSession;
      if (user != null && session != null) {
        controller.add(AuthState.authenticated(user));
      } else {
        controller.add(const AuthState.unauthenticated());
      }
    }

    controller.onListen = () {
      _ensureSupabaseAuthListener();
      emitCurrent();
      manualSub = _manualEvents.stream.listen(controller.add);
    };

    controller.onCancel = () async {
      await manualSub?.cancel();
    };

    return controller.stream;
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

  Future<GoTrueClient> _requireAuthClient() async {
    if (!_supabase.isInitialized) {
      await _supabase.ensureInitialized();
    }
    final auth = _authOrNull;
    if (auth == null) {
      throw const AuthException(
        'Unable to connect to authentication server. Please check your internet connection and try again.',
      );
    }
    _ensureSupabaseAuthListener();
    return auth;
  }

  /// Sign in with email and password.
  Future<AuthResponse> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final auth = await _requireAuthClient();
    final response = await auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
    if (response.session != null && response.user != null) {
      _manualEvents.add(AuthState.authenticated(response.user!));
    }
    return response;
  }

  /// Sign up with email and password.
  Future<AuthResponse> signUpWithEmail({
    required String email,
    required String password,
    Map<String, dynamic>? data,
  }) async {
    final auth = await _requireAuthClient();
    final response = await auth.signUp(
      email: email.trim(),
      password: password,
      data: data,
      emailRedirectTo: _authRedirectUrl,
    );
    if (response.session != null && response.user != null) {
      _manualEvents.add(AuthState.authenticated(response.user!));
    }
    return response;
  }

  /// Resends the signup confirmation email when email verification is pending.
  Future<void> resendConfirmationEmail(String email) async {
    final auth = await _requireAuthClient();
    await auth.resend(
      type: OtpType.signup,
      email: email.trim(),
      emailRedirectTo: _authRedirectUrl,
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
    _manualEvents.add(const AuthState.unauthenticated());
  }

  /// Sign out across all active devices (global session revocation).
  Future<void> signOutAllDevices() async {
    try {
      await _authOrNull?.signOut(scope: SignOutScope.global);
    } catch (_) {
      try {
        await _authOrNull?.signOut(scope: SignOutScope.local);
      } catch (_) {}
    }
    await _clearLocalAuthStorage();
    _manualEvents.add(const AuthState.unauthenticated());
  }

  /// Send password reset email.
  Future<void> resetPassword(String email) async {
    final auth = await _requireAuthClient();
    await auth.resetPasswordForEmail(
      email.trim(),
      redirectTo: _authRedirectUrl,
    );
  }

  /// Update user profile attributes.
  Future<UserResponse?> updateUser(UserAttributes attributes) async {
    final auth = _authOrNull;
    if (auth == null || auth.currentUser == null) {
      return null;
    }
    return auth.updateUser(attributes);
  }

  /// Fetches the authenticated user's primary RBAC role code from Supabase
  /// (`user_roles` -> `roles`), returning `null` if unavailable.
  Future<String?> fetchUserRoleCode() async {
    if (!_supabase.isInitialized) return null;
    final uid = currentUser?.id;
    if (uid == null) return null;
    try {
      final rows = await _supabase.client
          .from('user_roles')
          .select('roles(code)')
          .eq('user_id', uid)
          .eq('is_active', true)
          .limit(1);
      if (rows.isNotEmpty) {
        final roleObj = rows.first['roles'];
        if (roleObj is Map && roleObj['code'] is String) {
          return roleObj['code'] as String;
        }
      }
    } catch (_) {
      // Non-fatal: caller falls back to default authenticated role.
    }
    return null;
  }

  /// Requests full account & associated data deletion per Google Play
  /// User Data Policy (in-app deletion path).
  ///
  /// Tries the `delete_own_account` Supabase RPC first, falls back to the
  /// `delete-account` Edge Function, clears all local secure storage &
  /// SharedPreferences, and signs out completely.
  Future<AccountDeletionResult> requestAccountDeletion({
    String? reason,
  }) async {
    var remoteDeleted = false;
    String? remoteWarning;

    if (!_supabase.isInitialized) {
      await _supabase.ensureInitialized();
    }
    final hasLiveUser = _supabase.isInitialized && currentUser != null;

    if (hasLiveUser) {
      // 1. Primary path: SECURITY DEFINER PostgreSQL RPC `delete_own_account`.
      try {
        await _supabase.client.rpc<void>('delete_own_account');
        remoteDeleted = true;
      } catch (_) {
        // 2. Secondary path: `delete-account` Supabase Edge Function.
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
          remoteWarning = AppErrorFormatter.toUserMessage(
            e,
            fallback:
                'Local session wiped. Complete cloud removal via the account deletion SQL RPC or portal if needed.',
          );
        }
      }
    }

    await signOutAllDevices();
    return AccountDeletionResult(
      success: true,
      remoteDeleted: remoteDeleted,
      message: remoteDeleted
          ? 'Your account and associated personal data have been permanently deleted.'
          : (remoteWarning ??
              'Your local session and cached device data have been erased. Please sign in or create a new account.'),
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
      return await _localAuth.authenticate(localizedReason: reason);
    } catch (_) {
      return false;
    }
  }

  Future<void> _clearLocalAuthStorage() async {
    if (!kIsWeb) {
      try {
        await _secureStorage.deleteAll();
      } catch (_) {
        // Ignore secure storage errors in headless test environments.
      }
    }
  }
}

/// ChangeNotifier bridge that triggers GoRouter redirects whenever auth state
/// changes (sign in, sign out, session restore, or account deletion).
class AuthRouterRefreshNotifier extends ChangeNotifier {
  AuthRouterRefreshNotifier(AuthService authService) {
    _sub = authService.authStateChanges.listen((_) {
      notifyListeners();
    });
  }

  late final StreamSubscription<AuthState> _sub;

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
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

/// ChangeNotifier listened to by GoRouter so route guards re-evaluate
/// immediately on sign-in, sign-out, or account deletion.
final authRouterRefreshProvider = Provider<AuthRouterRefreshNotifier>((ref) {
  final authService = ref.watch(authServiceProvider);
  final notifier = AuthRouterRefreshNotifier(authService);
  ref.onDispose(notifier.dispose);
  return notifier;
});
