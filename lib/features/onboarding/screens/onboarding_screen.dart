import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:helpster_care/app/router/app_router.dart';
import 'package:helpster_care/app/theme/radius.dart';
import 'package:helpster_care/app/theme/spacing.dart';
import 'package:helpster_care/app/theme/theme_extensions.dart';
import 'package:helpster_care/core/services/auth_service.dart';
import 'package:helpster_care/core/services/tenant_context_provider.dart';
import 'package:helpster_care/features/authentication/routes/auth_routes.dart';

class _OnboardingSlide {
  const _OnboardingSlide({
    required this.icon,
    required this.badge,
    required this.title,
    required this.description,
    required this.highlights,
  });

  final IconData icon;
  final String badge;
  final String title;
  final String description;
  final List<String> highlights;
}

/// Brief, skippable 3-step onboarding & permission-education flow aligned with
/// 2026 Modern Android App Standards §03 & §09.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _pageIndex = 0;

  static const List<_OnboardingSlide> _slides = <_OnboardingSlide>[
    _OnboardingSlide(
      icon: Icons.health_and_safety_rounded,
      badge: 'OFFLINE-FIRST CARE',
      title: 'Coordinate Patients Anywhere',
      description:
          'Register charity patients, manage hospital beds, and track treatment approvals seamlessly—even when hospital Wi-Fi drops.',
      highlights: <String>[
        'Works offline with automatic sync when connectivity returns',
        'Adaptive layout across phones, foldables, and tablets',
        'Instant English & বাংলা switching from the top bar',
      ],
    ),
    _OnboardingSlide(
      icon: Icons.verified_user_rounded,
      badge: 'PRIVACY & SECURITY',
      title: 'Hospital-Scoped & Protected',
      description:
          'Every clinical record is protected with HTTPS encryption, PostgreSQL Row-Level Security (RLS), and optional biometric lock.',
      highlights: <String>[
        'Camera and microphone are only requested when you scan or dictate',
        'Medical data is excluded from Android cloud backups',
        'Full control over sessions, privacy policy, and account deletion',
      ],
    ),
    _OnboardingSlide(
      icon: Icons.auto_awesome_rounded,
      badge: 'CLINICIAN-VERIFIED AI',
      title: 'Smart Tools, Doctor-Led Decisions',
      description:
          'Use 10 AI decision-support modules, Global Search, Document Studio QR PDFs, and Bangladesh payment rails (Cash, bKash, Nagad, Card).',
      highlights: <String>[
        'AI never modifies clinical records autonomously',
        'Licensed clinician verification required before finalizing prescriptions',
        'Press Search (or Ctrl+K) anytime to jump to any module or record',
      ],
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _finish() {
    HapticFeedback.mediumImpact();
    ref.read(appContextProvider.notifier).markOnboardingCompleted();
    final isAuthenticated = ref.read(authServiceProvider).isAuthenticated;
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(isAuthenticated ? AppRoutes.dashboard : loginRoutePath);
    }
  }

  void _next() {
    HapticFeedback.selectionClick();
    if (_pageIndex < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    } else {
      _finish();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.helpsterColors;
    final isLast = _pageIndex == _slides.length - 1;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Welcome to Helpster Care'),
        actions: <Widget>[
          TextButton(
            onPressed: _finish,
            child: const Text(
              'Skip',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              children: <Widget>[
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: _slides.length,
                    onPageChanged: (idx) => setState(() => _pageIndex = idx),
                    itemBuilder: (context, idx) {
                      final slide = _slides[idx];
                      return SingleChildScrollView(
                        padding: const EdgeInsets.all(AppSpacing.xl),
                        child: Column(
                          children: <Widget>[
                            Container(
                              width: 88,
                              height: 88,
                              decoration: BoxDecoration(
                                color: semantic.brandTealSoft,
                                borderRadius: BorderRadius.circular(26),
                                border: Border.all(
                                  color: semantic.brandTeal.withValues(
                                    alpha: 0.35,
                                  ),
                                ),
                              ),
                              child: Icon(
                                slide.icon,
                                size: 44,
                                color: semantic.brandTeal,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: semantic.brandTealSoft,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                slide.badge,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: semantic.brandTeal,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.7,
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              slide.title,
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              slide.description,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                                height: 1.5,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(AppSpacing.md),
                              decoration: BoxDecoration(
                                color: semantic.card,
                                borderRadius: BorderRadius.circular(
                                  AppRadius.lg,
                                ),
                                border: Border.all(
                                  color: semantic.borderSubtle,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: slide.highlights
                                    .map(
                                      (point) => Padding(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 6,
                                        ),
                                        child: Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: <Widget>[
                                            Icon(
                                              Icons.check_circle_rounded,
                                              size: 18,
                                              color: semantic.brandTeal,
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: Text(
                                                point,
                                                style: theme.textTheme.bodySmall
                                                    ?.copyWith(height: 1.4),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    )
                                    .toList(),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    AppSpacing.sm,
                    AppSpacing.xl,
                    AppSpacing.lg,
                  ),
                  child: Column(
                    children: <Widget>[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List<Widget>.generate(_slides.length, (i) {
                          final active = i == _pageIndex;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            width: active ? 24 : 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: active
                                  ? semantic.brandTeal
                                  : semantic.borderStrong,
                              borderRadius: BorderRadius.circular(99),
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: _next,
                          icon: Icon(
                            isLast
                                ? Icons.check_rounded
                                : Icons.arrow_forward_rounded,
                          ),
                          label: Text(isLast ? 'Get Started' : 'Next'),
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
    );
  }
}
