import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:helpster_care/app/theme/theme_extensions.dart';
import 'package:helpster_care/core/services/tenant_context_provider.dart';
import 'package:helpster_care/shared/widgets/glowing_press_button.dart';
import 'package:helpster_care/shared/widgets/glowing_theme_toggle.dart';
import '../../dashboard/routes/dashboard_routes.dart';
import '../controllers/auth_controller.dart';
import '../routes/auth_routes.dart';
import '../states/auth_ui_state.dart';
import '../validators/auth_validators.dart' show validateEmail, validatePassword;
import '../widgets/auth_text_field.dart';

/// Official Helpster Care authentication screen visually matched to `AuthView.java`:
///
/// - Top utility bar (BadgeLogo + BrandWordmark + `EN/বাং` + `GlowingThemeToggle`)
/// - Dark-Forest Hero card with official `brand_logo_full.png` lockup & RLS notice
/// - Verified Email/Password sign-in with email verification resend support
///   and strict auth enforcement (zero unauthenticated mock workspace bypass).
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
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
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    await ref.read(authControllerProvider.notifier).signIn(
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );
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
          error ?? 'Verification email sent to $email. Please check your inbox.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final semantic = context.helpsterColors;
    final appCtx = ref.watch(appContextProvider);
    final authState = ref.watch(authControllerProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isBn = appCtx.isBangla;

    ref.listen(authControllerProvider, (prev, next) {
      if (next case AuthUiStateSuccess()) {
        context.go(DashboardRoutes.dashboard);
      }
    });

    final isLoading = authState is AuthUiStateSubmitting;

    return Scaffold(
      backgroundColor: semantic.canvas,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Top utility row
                    Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: const Color(0x66FFCC66),
                              width: 1.2,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Image.asset(
                            'assets/images/brand_logo_icon.png',
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                height: 20,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Image.asset(
                                    'assets/images/brand_wordmark.png',
                                    height: 20,
                                    fit: BoxFit.contain,
                                  ),
                                ),
                              ),
                              Text(
                                isBn
                                    ? 'অফিশিয়াল ক্লিনিক্যাল লগইন'
                                    : 'Official Clinical Access',
                                style: TextStyle(
                                  color: semantic.muted,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        GlowingPressButton(
                          borderRadius: 99,
                          onTap: () => ref
                              .read(appContextProvider.notifier)
                              .toggleLocale(),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: semantic.card,
                              borderRadius: BorderRadius.circular(99),
                              border: Border.all(color: semantic.borderSubtle),
                            ),
                            child: Text(
                              isBn ? 'EN' : 'বাং',
                              style: TextStyle(
                                color: semantic.ink,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        GlowingThemeToggle(
                          isDark: isDark,
                          width: 60,
                          height: 34,
                          onToggle: (dark) => ref
                              .read(appContextProvider.notifier)
                              .toggleDarkMode(dark),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Dark-Forest Hero Welcome Card with Official Full Lockup
                    Container(
                      padding: const EdgeInsets.all(14),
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
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: semantic.heroBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF062825),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: const Color(0x44FFCC66),
                                ),
                              ),
                              child: Image.asset(
                                'assets/images/brand_logo_full.png',
                                height: 126,
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0x245EEAD4),
                              borderRadius: BorderRadius.circular(99),
                              border: Border.all(
                                color: const Color(0x445EEAD4),
                              ),
                            ),
                            child: Text(
                              isBn
                                  ? 'মাল্টি-টেন্যান্ট · হাসপাতাল RLS সুরক্ষা'
                                  : 'MULTI-TENANT · HOSPITAL RLS ISOLATION',
                              style: const TextStyle(
                                color: Color(0xFFCCFBF1),
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            isBn
                                ? 'হেল্পস্টার কেয়ারে সাইন ইন করুন'
                                : 'Sign in to Helpster Care',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            isBn
                                ? 'আপনার নিবন্ধিত ইমেইল ও পাসওয়ার্ড দিয়ে লগইন করুন। প্রতিটি ব্যবহারকারীর তথ্য কঠোর RLS নিরাপত্তায় সুরক্ষিত।'
                                : 'Authenticate with your registered email and password. Every account is strictly isolated by PostgreSQL RLS.',
                            style: const TextStyle(
                              color: Color(0xFFBFE3DF),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Sign In Form Card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: semantic.card,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: semantic.borderSubtle),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (authState case AuthUiStateError(
                            :final message,
                          )) ...[
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0x22DC2626),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: const Color(0x66DC2626),
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    Icons.error_outline_rounded,
                                    color: semantic.danger,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      message,
                                      style: TextStyle(
                                        color: semantic.danger,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],
                          if (authState
                              case AuthUiStateEmailVerificationRequired(
                                :final email,
                                :final message,
                              )) ...[
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0x22F59E0B),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: const Color(0x66F59E0B),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    message,
                                    style: TextStyle(
                                      color: semantic.ink,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  TextButton.icon(
                                    onPressed: _resendingVerification
                                        ? null
                                        : () =>
                                              _handleResendVerification(email),
                                    icon: const Icon(
                                      Icons.mark_email_unread_outlined,
                                      size: 18,
                                    ),
                                    label: Text(
                                      _resendingVerification
                                          ? 'Sending...'
                                          : 'Resend Verification Email',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],
                          AuthTextField(
                            controller: _emailController,
                            label: isBn ? 'ইমেইল ঠিকানা' : 'Email Address',
                            hint: 'name@hospital.org',
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            prefixIcon: Icons.email_outlined,
                            validator: validateEmail,
                          ),
                          const SizedBox(height: 12),
                          AuthTextField(
                            controller: _passwordController,
                            label: isBn ? 'পাসওয়ার্ড' : 'Password',
                            obscureText: _obscurePassword,
                            textInputAction: TextInputAction.done,
                            prefixIcon: Icons.lock_outlined,
                            suffixIcon: IconButton(
                              tooltip: _obscurePassword
                                  ? 'Show password'
                                  : 'Hide password',
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                              onPressed: () => setState(
                                () => _obscurePassword = !_obscurePassword,
                              ),
                            ),
                            validator: validatePassword,
                          ),
                          const SizedBox(height: 6),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: isLoading
                                  ? null
                                  : () => context.push(forgotPasswordRoutePath),
                              child: Text(
                                isBn
                                    ? 'পাসওয়ার্ড ভুলে গেছেন?'
                                    : 'Forgot Password?',
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),

                          // Primary Sign In Button with press-only glowing rim
                          GlowingPressButton(
                            borderRadius: 14,
                            enabled: !isLoading,
                            onTap: _handleLogin,
                            child: Container(
                              height: 48,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: semantic.heroMid,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: const Color(0xFF2DD4BF),
                                ),
                              ),
                              child: isLoading
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Text(
                                      isBn
                                          ? 'সাইন ইন করুন'
                                          : 'Sign In with Email',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(height: 12),

                          Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                isBn
                                    ? 'অ্যাকাউন্ট নেই? '
                                    : "Don't have a staff account? ",
                                style: TextStyle(
                                  color: semantic.muted,
                                  fontSize: 12.5,
                                ),
                              ),
                              TextButton(
                                onPressed: isLoading
                                    ? null
                                    : () => context.push(signUpRoutePath),
                                child: Text(
                                  isBn
                                      ? 'অ্যাকাউন্ট তৈরি করুন'
                                      : 'Create Account',
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          TextButton.icon(
                            onPressed: isLoading
                                ? null
                                : () => context.push('/onboarding'),
                            icon: const Icon(
                              Icons.explore_outlined,
                              size: 16,
                            ),
                            label: Text(
                              isBn
                                  ? 'হেল্পস্টার কেয়ার পরিচিতি দেখুন'
                                  : 'How Helpster Care Works',
                              style: const TextStyle(fontSize: 12.5),
                            ),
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
