/// Authentication repository.
///
/// Mediates between the auth data source and the presentation layer. Exposes
/// typed result-like return values so callers can pattern-match without
/// try/catch (AGENTS.md §158, §164).
library;

import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:helpster_care/core/services/app_error_formatter.dart';

import '../datasources/remote/auth_datasource.dart';

/// Result of a sign-in or sign-up operation.
sealed class AuthResult {
  const AuthResult();
}

/// Operation succeeded.
class AuthSuccess extends AuthResult {
  const AuthSuccess({
    this.userId,
    this.user,
    this.requiresEmailVerification = false,
  });

  final String? userId;
  final User? user;
  final bool requiresEmailVerification;
}

/// Operation failed.
class AuthFailure extends AuthResult {
  const AuthFailure(this.message, {this.isEmailUnconfirmed = false});

  final String message;
  final bool isEmailUnconfirmed;
}

/// Repository for authentication operations.
class AuthRepository {
  /// Creates an [AuthRepository] backed by [dataSource].
  AuthRepository({required AuthRemoteDataSource dataSource})
      : _dataSource = dataSource;

  final AuthRemoteDataSource _dataSource;

  /// Sign in with email and password.
  Future<AuthResult> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _dataSource.signIn(
        email: email,
        password: password,
      );
      if (response.session == null || response.user == null) {
        return const AuthFailure(
          'Sign-in did not return an active session. Please verify your email or try again.',
        );
      }
      return AuthSuccess(
        userId: response.user?.id,
        user: response.user,
      );
    } catch (e) {
      final unconfirmed = e is AuthException &&
          e.message.toLowerCase().contains('email not confirmed');
      return AuthFailure(_mapError(e), isEmailUnconfirmed: unconfirmed);
    }
  }

  /// Sign up with email and password.
  Future<AuthResult> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    try {
      final response = await _dataSource.signUp(
        email: email,
        password: password,
        data: <String, dynamic>{'full_name': fullName},
      );
      final requiresVerification = response.session == null;
      return AuthSuccess(
        userId: response.user?.id,
        user: response.user,
        requiresEmailVerification: requiresVerification,
      );
    } catch (e) {
      return AuthFailure(_mapError(e));
    }
  }

  /// Resend signup verification email.
  Future<String?> resendConfirmationEmail(String email) async {
    try {
      await _dataSource.resendConfirmationEmail(email);
      return null;
    } catch (e) {
      return _mapError(e);
    }
  }

  /// Send a password reset email.
  Future<String?> resetPassword(String email) async {
    try {
      await _dataSource.resetPassword(email);
      return null;
    } catch (e) {
      return _mapError(e);
    }
  }

  /// Fetches the authenticated user's primary RBAC role code from Supabase.
  Future<String?> fetchUserRoleCode() => _dataSource.fetchUserRoleCode();

  /// Sign out the current user.
  Future<void> signOut() => _dataSource.signOut();

  /// Map an exception to a user-facing, PHI-safe error message.
  String _mapError(Object error) {
    return AppErrorFormatter.toUserMessage(error);
  }
}
