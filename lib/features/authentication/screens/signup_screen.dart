import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:helpster_care/app/theme/radius.dart';
import 'package:helpster_care/app/theme/spacing.dart';
import 'package:helpster_care/app/theme/theme_extensions.dart';
import 'package:helpster_care/shared/widgets/glowing_press_button.dart';
import 'package:helpster_care/features/dashboard/routes/dashboard_routes.dart';

import '../controllers/auth_controller.dart';
import '../states/auth_ui_state.dart';
import '../validators/auth_validators.dart'
    show validateEmail, validateFullName, validatePassword;
import '../widgets/auth_text_field.dart';

/// Production registration screen matching Helpster Care's Dark-Forest visual
/// identity, with password guidance, Privacy/Terms consent, and accessible controls.
class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _acceptedPolicy = false;
  bool _showPolicyError = false;

  bool _resendingVerification = false;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(() {
      if (mounted) {
        ref.read(authControllerProvider.notifier).resetState();
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleResendVerification(String email) async {
    setState(() => _resendingVerification = true);
    final error = await ref
        .read(authControllerProvider.notifier)
        .resendConfirmationEmail(email);
    if (!mounted) return;
    setState(() => _resendingVerification = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          error ?? 'Verification email resent to $email.',
        ),
      ),
    );
  }

  Future<void> _handleSignUp() async {
    final validForm = _formKey.currentState?.validate() ?? false;
    if (!_acceptedPolicy) {
      setState(() => _showPolicyError = true);
    }
    if (!validForm || !_acceptedPolicy) return;

    setState(() => _showPolicyError = false);
    FocusScope.of(context).unfocus();
    await ref.read(authControllerProvider.notifier).signUp(
      fullName: _nameController.text.trim(),
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );
  }

  void _showLegalSummarySheet(BuildContext context) {
    final theme = Theme.of(context);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Privacy Policy & Terms Summary',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Helpster Care collects your staff account details (name, work email, '
                'and hospital role) solely to authenticate access and enforce hospital-scoped '
                'Row-Level Security (RLS). Clinical records are protected in transit over HTTPS/TLS '
                'and excluded from Android cloud backups. AI clinical modules provide decision support '
                'only and require licensed clinician review. You may request permanent account and '
                'associated data deletion anytime from Settings > Delete Account.',
                style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Understood'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.helpsterColors;
    final authState = ref.watch(authControllerProvider);
    final isSubmitting = authState is AuthUiStateSubmitting;

    ref.listen(authControllerProvider, (prev, next) {
      if (next case AuthUiStateSuccess(:final message)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message)),
        );
        context.go(DashboardRoutes.dashboard);
      }
    });

    return Scaffold(
      backgroundColor: semantic.canvas,
      appBar: AppBar(
        backgroundColor: semantic.heroStart,
        foregroundColor: Colors.white,
        title: const Text('Create Staff Account'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    // Dark-Forest brand header
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: <Color>[
                            semantic.heroStart,
                            semantic.heroMid,
                            semantic.heroEnd,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: semantic.heroBorder),
                      ),
                      child: Column(
                        children: <Widget>[
                          ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Image.asset(
                              'assets/images/brand_logo_icon.png',
                              height: 56,
                              width: 56,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Join Helpster Care',
                            style: theme.textTheme.titleLarge?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Hospital-scoped humanitarian care workspace with RLS security',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: const Color(0xFF9ED4CE),
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    // Form card
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: semantic.card,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: semantic.borderSubtle),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          if (authState case AuthUiStateError(:final message)) ...[
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.errorContainer,
                                borderRadius: BorderRadius.circular(AppRadius.sm),
                              ),
                              child: Row(
                                children: <Widget>[
                                  Icon(
                                    Icons.error_outline_rounded,
                                    color: theme.colorScheme.onErrorContainer,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      message,
                                      style: TextStyle(
                                        color: theme.colorScheme.onErrorContainer,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                          ],
                          if (authState
                              case AuthUiStateEmailVerificationRequired(
                                :final email,
                                :final message,
                              )) ...[
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: semantic.brandTealSoft,
                                borderRadius: BorderRadius.circular(AppRadius.sm),
                                border: Border.all(color: semantic.brandTealBorder),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Row(
                                    children: <Widget>[
                                      Icon(
                                        Icons.mark_email_read_outlined,
                                        color: semantic.brandTeal,
                                        size: 20,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          'Verify Your Email',
                                          style: theme.textTheme.titleSmall?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    message,
                                    style: theme.textTheme.bodySmall,
                                  ),
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: <Widget>[
                                      FilledButton.tonal(
                                        onPressed: () => context.go('/login'),
                                        child: const Text('Go to Sign In'),
                                      ),
                                      TextButton(
                                        onPressed: _resendingVerification
                                            ? null
                                            : () => _handleResendVerification(email),
                                        child: Text(
                                          _resendingVerification
                                              ? 'Sending...'
                                              : 'Resend Email',
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                          ],

                          AuthTextField(
                            controller: _nameController,
                            label: 'Full Name',
                            hint: 'Dr. / Staff full name',
                            prefixIcon: Icons.person_outlined,
                            textInputAction: TextInputAction.next,
                            validator: validateFullName,
                          ),
                          const SizedBox(height: AppSpacing.md),

                          AuthTextField(
                            controller: _emailController,
                            label: 'Work Email',
                            hint: 'name@hospital.org',
                            keyboardType: TextInputType.emailAddress,
                            prefixIcon: Icons.email_outlined,
                            textInputAction: TextInputAction.next,
                            validator: validateEmail,
                          ),
                          const SizedBox(height: AppSpacing.md),

                          AuthTextField(
                            controller: _passwordController,
                            label: 'Password',
                            hint: 'At least 8 characters (letters + numbers)',
                            obscureText: _obscurePassword,
                            prefixIcon: Icons.lock_outlined,
                            textInputAction: TextInputAction.next,
                            suffixIcon: IconButton(
                              tooltip: _obscurePassword
                                  ? 'Show password'
                                  : 'Hide password',
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                size: 20,
                              ),
                              onPressed: () => setState(
                                () => _obscurePassword = !_obscurePassword,
                              ),
                            ),
                            validator: validatePassword,
                          ),
                          const SizedBox(height: AppSpacing.md),

                          AuthTextField(
                            controller: _confirmPasswordController,
                            label: 'Confirm Password',
                            hint: 'Re-enter your password',
                            obscureText: _obscureConfirm,
                            prefixIcon: Icons.lock_outlined,
                            textInputAction: TextInputAction.done,
                            suffixIcon: IconButton(
                              tooltip: _obscureConfirm
                                  ? 'Show confirm password'
                                  : 'Hide confirm password',
                              icon: Icon(
                                _obscureConfirm
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                size: 20,
                              ),
                              onPressed: () => setState(
                                () => _obscureConfirm = !_obscureConfirm,
                              ),
                            ),
                            validator: (value) {
                              if (value != _passwordController.text) {
                                return 'Passwords do not match';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: AppSpacing.md),

                          // Affirmative privacy & terms consent (Play User Data Policy)
                          InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: isSubmitting
                                ? null
                                : () => setState(() {
                                    _acceptedPolicy = !_acceptedPolicy;
                                    if (_acceptedPolicy) {
                                      _showPolicyError = false;
                                    }
                                  }),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Checkbox(
                                    value: _acceptedPolicy,
                                    onChanged: isSubmitting
                                        ? null
                                        : (v) => setState(() {
                                            _acceptedPolicy = v ?? false;
                                            if (_acceptedPolicy) {
                                              _showPolicyError = false;
                                            }
                                          }),
                                  ),
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.only(top: 10),
                                      child: Wrap(
                                        children: <Widget>[
                                          Text(
                                            'I agree to the Helpster Care ',
                                            style: theme.textTheme.bodySmall,
                                          ),
                                          GestureDetector(
                                            onTap: () =>
                                                _showLegalSummarySheet(context),
                                            child: Text(
                                              'Privacy Policy & Terms',
                                              style: theme.textTheme.bodySmall
                                                  ?.copyWith(
                                                color:
                                                    theme.colorScheme.primary,
                                                fontWeight: FontWeight.w700,
                                                decoration:
                                                    TextDecoration.underline,
                                              ),
                                            ),
                                          ),
                                          Text(
                                            ' and understand AI outputs require clinician verification.',
                                            style: theme.textTheme.bodySmall,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (_showPolicyError)
                            Padding(
                              padding: const EdgeInsets.only(
                                left: 12,
                                bottom: 8,
                              ),
                              child: Text(
                                'Please accept the Privacy Policy & Terms to create an account.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.error,
                                ),
                              ),
                            ),
                          const SizedBox(height: AppSpacing.md),

                          GlowingPressButton(
                            onTap: isSubmitting ? null : _handleSignUp,
                            borderRadius: 14,
                            child: Container(
                              height: 50,
                              decoration: BoxDecoration(
                                color: semantic.heroMid,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: const Color(0xFF2DD4BF),
                                ),
                              ),
                              child: Center(
                                child: isSubmitting
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Text(
                                        'Create Account',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 15,
                                        ),
                                      ),
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),

                          Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: <Widget>[
                              Text(
                                'Already have an account? ',
                                style: theme.textTheme.bodyMedium,
                              ),
                              TextButton(
                                onPressed: isSubmitting
                                    ? null
                                    : () => context.go('/login'),
                                child: const Text('Sign In'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
