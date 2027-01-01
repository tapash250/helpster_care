import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:helpster_care/app/theme/spacing.dart';
import 'package:helpster_care/app/theme/theme_extensions.dart';
import 'package:helpster_care/features/ai_copilot/controllers/ai_copilot_controller.dart';
import 'package:helpster_care/shared/widgets/permission_gate.dart';

/// Helpster AI Clinical Copilot Hub — all 10 official AI modules, structured JSON
/// tool-calling, voice command bar, and mandatory clinician verification gate.
class AiCopilotScreen extends ConsumerStatefulWidget {
  const AiCopilotScreen({super.key});

  @override
  ConsumerState<AiCopilotScreen> createState() => _AiCopilotScreenState();
}

class _AiCopilotScreenState extends ConsumerState<AiCopilotScreen> {
  final TextEditingController _promptCtrl = TextEditingController();

  @override
  void dispose() {
    _promptCtrl.dispose();
    super.dispose();
  }

  void _executeToolNavigation(AiToolCallPayload toolCall) {
    if (toolCall.tool == 'open_page') {
      final page = toolCall.parameters['page']?.toString() ?? 'dashboard';
      switch (page) {
        case 'hospitals':
          context.go('/hospitals');
          return;
        case 'payments':
          context.go('/payments');
          return;
        case 'chat':
          context.go('/staff-chat');
          return;
        case 'patients':
          context.go('/patients');
          return;
        default:
          context.go('/');
          return;
      }
    }
    if (toolCall.tool == 'fill_invoice_form' ||
        toolCall.tool == 'generate_invoice' ||
        toolCall.tool == 'generate_prescription' ||
        toolCall.tool == 'generate_certificate' ||
        toolCall.tool == 'fill_report_form') {
      context.go('/document-studio');
    }
  }

  @override
  Widget build(BuildContext context) {
    final aiState = ref.watch(aiCopilotProvider);
    final ctrl = ref.read(aiCopilotProvider.notifier);
    final theme = Theme.of(context);
    final semantic = context.helpsterColors;

    return PermissionGate(
      permission: 'ai.use',
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          // Branded AI Copilot Banner
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      ClipOval(
                        child: Image.asset(
                          'assets/images/brand_logo_icon.png',
                          width: 44,
                          height: 44,
                          errorBuilder: (_, _, _) => Icon(
                            Icons.auto_awesome_rounded,
                            size: 36,
                            color: semantic.aiAccent,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Helpster AI Clinical Copilot',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              'OpenRouter Proxy • Llama-3.1-70B / Gemini Flash / Mixtral • RLS Isolated',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Decision support only. AI suggestions never modify records automatically — licensed clinician verification is mandatory.',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: semantic.warning,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _promptCtrl,
                          decoration: const InputDecoration(
                            hintText: 'Voice/Text tool command (e.g. "Create invoice" or "Open payments")',
                            isDense: true,
                          ),
                          onSubmitted: (val) {
                            if (val.trim().isNotEmpty) {
                              ctrl.runVoiceOrTextToolCommand(val);
                              _promptCtrl.clear();
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      IconButton.filledTonal(
                        tooltip: 'Voice-to-Tool Command',
                        onPressed: () {
                          ctrl.runVoiceOrTextToolCommand(
                            'Generate Bangladesh generic prescription for fever',
                          );
                        },
                        icon: const Icon(Icons.mic_rounded),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      IconButton.filled(
                        tooltip: 'Run Tool Command',
                        onPressed: () {
                          final q = _promptCtrl.text.trim().isEmpty
                              ? 'Create hospital invoice'
                              : _promptCtrl.text.trim();
                          ctrl.runVoiceOrTextToolCommand(q);
                          _promptCtrl.clear();
                        },
                        icon: const Icon(Icons.send_rounded),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: AppSpacing.md),
          Text(
            '10 Official Helpster AI Modules',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),

          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 260,
              mainAxisExtent: 122,
              crossAxisSpacing: AppSpacing.sm,
              mainAxisSpacing: AppSpacing.sm,
            ),
            itemCount: aiState.modules.length,
            itemBuilder: (context, idx) {
              final mod = aiState.modules[idx];
              return Card(
                child: InkWell(
                  onTap: () => ctrl.runModule(mod.key),
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                mod.title,
                                style: theme.textTheme.labelLarge?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Icon(
                              Icons.play_arrow_rounded,
                              size: 18,
                              color: semantic.aiAccent,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Expanded(
                          child: Text(
                            mod.subtitle,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          '${mod.category} • ${mod.modelTier}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: semantic.aiAccent,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),

          if (aiState.insights.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              'AI Copilot Outputs (${aiState.insights.length})',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            ...aiState.insights.map((ins) {
              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                ins.title,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Chip(
                              label: Text(
                                ins.clinicianVerified
                                    ? 'Verified & Saved'
                                    : 'Unverified Draft',
                              ),
                              backgroundColor:
                                  (ins.clinicianVerified
                                          ? semantic.success
                                          : semantic.warning)
                                      .withValues(alpha: 0.16),
                            ),
                          ],
                        ),
                        Text(
                          '${ins.modelId} • ${ins.scopeLabel}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(ins.summary),
                        const SizedBox(height: AppSpacing.xs),
                        ...ins.bullets.map((b) => Text('• $b')),
                        if (ins.toolCall != null) ...[
                          const SizedBox(height: AppSpacing.xs),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(AppSpacing.sm),
                            color: theme.colorScheme.surfaceContainerHighest,
                            child: Text(
                              jsonEncode(ins.toolCall!.toJson()),
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontFamily: 'monospace',
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.sm),
                        Wrap(
                          spacing: AppSpacing.sm,
                          children: [
                            if (!ins.clinicianVerified)
                              FilledButton.icon(
                                onPressed: () =>
                                    ctrl.verifyAndCommitInsight(ins.id),
                                icon: const Icon(
                                  Icons.verified_rounded,
                                  size: 16,
                                ),
                                label: const Text('Verify & Save Care Note'),
                              ),
                            if (ins.toolCall != null)
                              FilledButton.tonalIcon(
                                onPressed: () =>
                                    _executeToolNavigation(ins.toolCall!),
                                icon: const Icon(
                                  Icons.open_in_new_rounded,
                                  size: 16,
                                ),
                                label: Text('Execute ${ins.toolCall!.tool}'),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}
