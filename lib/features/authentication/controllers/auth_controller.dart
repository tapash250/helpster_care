/// Riverpod notifier for authentication actions.
///
/// Uses the `@riverpod` annotation (riverpod_generator) to produce the
/// provider. After running `dart run build_runner build`, the generated
/// `auth_controller.g.dart` file is created automatically.
///
/// This notifier manages form submission lifecycle — idle → submitting →
/// success | emailVerificationRequired | error — delegates auth work to
/// [AuthRepository], and hydrates [appContextProvider] on live sign-in.
library;

import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:helpster_care/core/services/tenant_context_provider.dart';

import '../providers/auth_providers.dart';
import '../repositories/auth_repository.dart';
import '../states/auth_ui_state.dart';

part 'auth_controller.g.dart';

/// Notifier that manages authentication UI state transitions.
@riverpod
class AuthController extends _$AuthController {
  @override
  AuthUiState build() => const AuthUiState.idle();

  AuthRepository get _repository => ref.read(authRepositoryProvider);

  /// Sign in with [email] and [password].
  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    state = const AuthUiState.submitting();
    final result = await _repository.signIn(email: email, password: password);
    switch (result) {
      case AuthSuccess(:final user):
        if (user != null) {
          final roleCode = await _repository.fetchUserRoleCode();
          ref
              .read(appContextProvider.notifier)
              .syncFromAuthenticatedUser(user, roleCode: roleCode);
        }
        state = const AuthUiState.success('Signed in successfully');
      case AuthFailure(:final message, :final isEmailUnconfirmed):
        if (isEmailUnconfirmed) {
          state = AuthUiState.emailVerificationRequired(
            email: email.trim(),
            message: message,
          );
        } else {
          state = AuthUiState.error(message);
        }
    }
  }

  /// Sign up with [fullName], [email], and [password].
  Future<void> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    state = const AuthUiState.submitting();
    final result = await _repository.signUp(
      fullName: fullName,
      email: email,
      password: password,
    );
    switch (result) {
      case AuthSuccess(:final user, :final requiresEmailVerification):
        if (requiresEmailVerification) {
          state = AuthUiState.emailVerificationRequired(
            email: email.trim(),
            message:
                'Account created! Please check your email inbox and click the confirmation link before signing in.',
          );
        } else {
          if (user != null) {
            final roleCode = await _repository.fetchUserRoleCode();
            ref
                .read(appContextProvider.notifier)
                .syncFromAuthenticatedUser(user, roleCode: roleCode);
          }
          state = const AuthUiState.success('Account created successfully');
        }
      case AuthFailure(:final message):
        state = AuthUiState.error(message);
    }
  }

  /// Resend the verification email for [email].
  Future<String?> resendConfirmationEmail(String email) async {
    return _repository.resendConfirmationEmail(email);
  }

  /// Send a password reset email to [email].
  Future<void> resetPassword(String email) async {
    state = const AuthUiState.submitting();
    final error = await _repository.resetPassword(email);
    if (error != null) {
      state = AuthUiState.error(error);
    } else {
      state = const AuthUiState.success(
        'Password reset email sent. Check your inbox.',
      );
    }
  }

  /// Reset state back to idle (e.g. after dismissing an error or signing out).
  void resetState() {
    state = const AuthUiState.idle();
  }
}
