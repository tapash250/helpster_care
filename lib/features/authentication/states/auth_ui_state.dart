/// UI states for the authentication flow.
///
/// Represents the current status of an auth operation so screens can render
/// loading indicators, verification prompts, error banners, and success
/// navigation consistently.
library;

/// States that the authentication UI can be in.
sealed class AuthUiState {
  const AuthUiState();

  /// Initial idle state — no operation in progress.
  const factory AuthUiState.idle() = AuthUiStateIdle;

  /// An auth operation is in progress (sign in, sign up, or password reset).
  const factory AuthUiState.submitting() = AuthUiStateSubmitting;

  /// The last operation completed with an active session or completed reset.
  const factory AuthUiState.success([String message]) = AuthUiStateSuccess;

  /// Account created (or sign-in attempted) but email confirmation is required.
  const factory AuthUiState.emailVerificationRequired({
    required String email,
    required String message,
  }) = AuthUiStateEmailVerificationRequired;

  /// The last operation failed with an error.
  const factory AuthUiState.error(String message) = AuthUiStateError;

  /// Pattern-matching helper compatible with Freezed-style `.maybeWhen(...)`.
  T maybeWhen<T>({
    T Function()? idle,
    T Function()? submitting,
    T Function(String message)? success,
    T Function(String email, String message)? emailVerificationRequired,
    T Function(String message)? error,
    required T Function() orElse,
  }) {
    final self = this;
    if (self is AuthUiStateIdle && idle != null) return idle();
    if (self is AuthUiStateSubmitting && submitting != null) {
      return submitting();
    }
    if (self is AuthUiStateSuccess && success != null) {
      return success(self.message);
    }
    if (self is AuthUiStateEmailVerificationRequired &&
        emailVerificationRequired != null) {
      return emailVerificationRequired(self.email, self.message);
    }
    if (self is AuthUiStateError && error != null) return error(self.message);
    return orElse();
  }
}

class AuthUiStateIdle extends AuthUiState {
  const AuthUiStateIdle();
}

class AuthUiStateSubmitting extends AuthUiState {
  const AuthUiStateSubmitting();
}

class AuthUiStateSuccess extends AuthUiState {
  const AuthUiStateSuccess([this.message = '']);
  final String message;
}

class AuthUiStateEmailVerificationRequired extends AuthUiState {
  const AuthUiStateEmailVerificationRequired({
    required this.email,
    required this.message,
  });

  final String email;
  final String message;
}

class AuthUiStateError extends AuthUiState {
  const AuthUiStateError(this.message);
  final String message;
}
