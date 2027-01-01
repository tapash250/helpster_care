import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:helpster_care/app/theme/spacing.dart';
import 'package:helpster_care/core/services/auth_service.dart';
import 'package:helpster_care/features/dashboard/routes/dashboard_routes.dart';

import '../routes/auth_routes.dart';

/// Landing screen for `io.helpstercare.app://login-callback` deep links.
///
/// While `supabase_flutter` exchanges the incoming verification or recovery
/// token asynchronously, this screen prevents a 404 flash and automatically
/// transitions into the workspace once a valid session is emitted, or displays
/// any link error with a direct action back to [LoginScreen].
class AuthCallbackScreen extends ConsumerWidget {
  const AuthCallbackScreen({
    super.key,
    this.errorDescription,
  });

  final String? errorDescription;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final authService = ref.watch(authServiceProvider);

    // Watch auth stream so screen reacts immediately if deep-link token
    // exchange completes after mounting.
    ref.watch(authStateProvider);
    if (authService.isAuthenticated) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          context.go(DashboardRoutes.dashboard);
        }
      });
    }

    final hasError =
        errorDescription != null && errorDescription!.trim().isNotEmpty;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    hasError
                        ? Icons.error_outline_rounded
                        : Icons.verified_user_outlined,
                    size: 52,
                    color: hasError
                        ? theme.colorScheme.error
                        : theme.colorScheme.primary,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    hasError
                        ? 'Verification Link Issue'
                        : 'Completing Email Verification',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    hasError
                        ? errorDescription!
                        : 'Finalizing your Helpster Care session. If your email is already confirmed, you can sign in right away.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      height: 1.45,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  if (!hasError) ...<Widget>[
                    const SizedBox(height: AppSpacing.lg),
                    const CircularProgressIndicator(),
                  ],
                  const SizedBox(height: AppSpacing.xl),
                  FilledButton.icon(
                    onPressed: () => context.go(loginRoutePath),
                    icon: const Icon(Icons.login_rounded),
                    label: const Text('Continue to Sign In'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
