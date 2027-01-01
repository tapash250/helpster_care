import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:helpster_care/app/theme/radius.dart';
import 'package:helpster_care/app/theme/spacing.dart';
import 'package:helpster_care/app/theme/theme_extensions.dart';
import 'package:helpster_care/core/services/supabase_service.dart';
import 'package:helpster_care/core/services/tenant_context_provider.dart';
import 'package:helpster_care/features/settings/providers/settings_providers.dart';

class _FaqEntry {
  const _FaqEntry({
    required this.question,
    required this.answer,
    required this.category,
  });

  final String question;
  final String answer;
  final String category;
}

/// Dedicated Help, FAQs & Troubleshooting screen (2026 Playbook §03 & §11).
class HelpSupportScreen extends ConsumerStatefulWidget {
  const HelpSupportScreen({super.key});

  @override
  ConsumerState<HelpSupportScreen> createState() => _HelpSupportScreenState();
}

class _HelpSupportScreenState extends ConsumerState<HelpSupportScreen> {
  String _search = '';

  static const List<_FaqEntry> _faqs = <_FaqEntry>[
    _FaqEntry(
      category: 'Account & Sign In',
      question: 'My confirmation email link did not open the app. What should I do?',
      answer:
          'First try signing in directly—Supabase confirms your email on its server before redirecting. '
          'For future links to jump directly into Helpster Care, ensure your Supabase project Authentication > '
          'URL Configuration includes io.helpstercare.app://login-callback as Site URL and Redirect URL.',
    ),
    _FaqEntry(
      category: 'Offline & Sync',
      question: 'Can I register patients or record payments without internet?',
      answer:
          'Yes. Helpster Care queues patient intake, clinical updates, and payments locally when offline. '
          'An amber Offline Mode banner appears at the top showing how many changes are queued. '
          'Tap Reconnect & Sync once internet returns.',
    ),
    _FaqEntry(
      category: 'Security & Roles',
      question: 'Why do I only see my assigned hospital and patients?',
      answer:
          'Helpster Care enforces strict hospital-level isolation via PostgreSQL Row-Level Security (RLS). '
          'Only Super Admins have cross-hospital visibility. All role permissions are verified on the backend.',
    ),
    _FaqEntry(
      category: 'Clinical AI Safety',
      question: 'Can AI Copilot modify patient records or finalize prescriptions?',
      answer:
          'No. All 10 AI Copilot modules provide non-diagnostic decision support only. '
          'A licensed clinician must explicitly review and verify every OCR extraction or draft prescription before finalization or PDF export.',
    ),
    _FaqEntry(
      category: 'Accessibility',
      question: 'How do I enlarge text or reduce animations?',
      answer:
          'Open Settings > Accessibility. You can follow your Android system font size or pick a custom scale (85%–140%), '
          'and enable Reduce Motion to disable shimmering and press-orbit animations.',
    ),
    _FaqEntry(
      category: 'Privacy & Data',
      question: 'How do I permanently delete my account and personal data?',
      answer:
          'Go to Settings > Security & Privacy > Delete Account & Associated Data. '
          'After confirmation, Helpster Care erases your remote auth profile and wipes all local session tokens and cached workspace state.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.helpsterColors;
    final appCtx = ref.watch(appContextProvider);
    final settings = ref.watch(settingsProvider);
    final backendConnected = SupabaseService.instance.isInitialized;

    final query = _search.trim().toLowerCase();
    final visibleFaqs = query.isEmpty
        ? _faqs
        : _faqs.where((f) {
            return f.question.toLowerCase().contains(query) ||
                f.answer.toLowerCase().contains(query) ||
                f.category.toLowerCase().contains(query);
          }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Help & Support'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.xxl,
            ),
            children: <Widget>[
              // ── PHI-Safe Diagnostic Status Banner ───────────────────────
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: semantic.card,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  border: Border.all(color: semantic.borderSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Icon(
                          backendConnected
                              ? Icons.cloud_done_rounded
                              : Icons.cloud_off_rounded,
                          color: backendConnected
                              ? semantic.brandTeal
                              : semantic.warning,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            'System Diagnostics (PHI-Safe)',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Text(
                          'v${settings.appVersion}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: semantic.brandTeal,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: <Widget>[
                        _StatusChip(
                          label: backendConnected
                              ? 'Backend: Ready'
                              : 'Backend: Offline',
                          ok: backendConnected,
                        ),
                        _StatusChip(
                          label: appCtx.isOffline
                              ? 'Sync: Offline (${appCtx.pendingSyncCount} queued)'
                              : 'Sync: Online',
                          ok: !appCtx.isOffline,
                        ),
                        _StatusChip(
                          label:
                              'Theme: ${appCtx.themeMode.name.toUpperCase()}',
                          ok: true,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // ── Quick Support Actions ───────────────────────────────────
              Row(
                children: <Widget>[
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        context.push('/onboarding');
                      },
                      icon: const Icon(Icons.play_circle_outline_rounded),
                      label: const Text('Welcome Tour'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        Clipboard.setData(
                          const ClipboardData(text: 'support@helpstercare.org'),
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Copied support@helpstercare.org to clipboard.',
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.support_agent_rounded),
                      label: const Text('Copy Support Email'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),

              // ── Searchable FAQ Accordion ────────────────────────────────
              Text(
                'Frequently Asked Questions',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextField(
                onChanged: (v) => setState(() => _search = v),
                decoration: const InputDecoration(
                  hintText: 'Search FAQs & troubleshooting...',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              if (visibleFaqs.isEmpty)
                Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: semantic.card,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    border: Border.all(color: semantic.borderSubtle),
                  ),
                  child: Column(
                    children: <Widget>[
                      Icon(
                        Icons.help_outline_rounded,
                        size: 40,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'No FAQ matched "$_search"',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Contact support@helpstercare.org for clinical or technical assistance.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                )
              else
                ...visibleFaqs.map(
                  (faq) => Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: Material(
                      color: semantic.card,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                        side: BorderSide(color: semantic.borderSubtle),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: ExpansionTile(
                        tilePadding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: 4,
                        ),
                        childrenPadding: const EdgeInsets.fromLTRB(
                          AppSpacing.md,
                          0,
                          AppSpacing.md,
                          AppSpacing.md,
                        ),
                        title: Text(
                          faq.question,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          faq.category,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: semantic.brandTeal,
                          ),
                        ),
                        children: <Widget>[
                          Text(
                            faq.answer,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label, required this.ok});

  final String label;
  final bool ok;

  @override
  Widget build(BuildContext context) {
    final semantic = context.helpsterColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: ok
            ? semantic.brandTealSoft
            : semantic.warning.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            ok ? Icons.check_circle_outline_rounded : Icons.warning_amber_rounded,
            size: 14,
            color: ok ? semantic.brandTeal : semantic.warning,
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: ok ? semantic.brandTeal : semantic.warning,
            ),
          ),
        ],
      ),
    );
  }
}
