import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:helpster_care/app/theme/spacing.dart';
import 'package:helpster_care/app/theme/theme_extensions.dart';
import 'package:helpster_care/shared/widgets/permission_gate.dart';

@immutable
class AuditLogEntry {
  const AuditLogEntry({
    required this.id,
    required this.action,
    required this.entity,
    required this.actor,
    required this.edgeFunction,
    required this.ipAddress,
    required this.timestamp,
    required this.summary,
  });

  final String id;
  final String action;
  final String entity;
  final String actor;
  final String edgeFunction;
  final String ipAddress;
  final String timestamp;
  final String summary;
}

/// Immutable compliance Audit Trail screen (append-only, PHI-redacted — AGENTS.md §2 & §4).
class AuditLogScreen extends ConsumerWidget {
  const AuditLogScreen({super.key});

  static const List<AuditLogEntry> _entries = <AuditLogEntry>[
    AuditLogEntry(
      id: 'aud-101',
      action: 'PATIENT_APPROVED',
      entity: 'approvals',
      actor: 'Admin Zahidul Islam',
      edgeFunction: 'approve-patient',
      ipAddress: '103.112.44.18',
      timestamp: '2026-12-30 09:42 UTC',
      summary: 'Separation of duties verified; status transitioned MEDICAL_REVIEW -> APPROVED.',
    ),
    AuditLogEntry(
      id: 'aud-102',
      action: 'PAYMENT_RECORDED',
      entity: 'payments',
      actor: 'Case Manager Nusrat',
      edgeFunction: 'record-payment',
      ipAddress: '103.112.44.22',
      timestamp: '2026-12-30 10:05 UTC',
      summary: 'bKash receipt RCP-2026-8F41C2 recorded (BDT 4,500); invoice reconciled to PAID.',
    ),
    AuditLogEntry(
      id: 'aud-103',
      action: 'AI_PRESCRIPTION_GENERATOR',
      entity: 'ai_requests_log',
      actor: 'Dr. Tapash Paul',
      edgeFunction: 'ai-copilot-proxy',
      ipAddress: '103.112.44.10',
      timestamp: '2026-12-30 10:18 UTC',
      summary: 'Llama-3.1-70B draft generated (temp 0.25); clinician verification flag recorded.',
    ),
    AuditLogEntry(
      id: 'aud-104',
      action: 'STAFF_CHAT_MESSAGE_SENT',
      entity: 'chat_messages',
      actor: 'Dr. Farhana Rahman',
      edgeFunction: 'staff-chat-send',
      ipAddress: '103.112.44.15',
      timestamp: '2026-12-30 10:25 UTC',
      summary: 'Hospital-isolated message sent in DMCH Surgical Rounds (RLS verified).',
    ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final semantic = context.helpsterColors;

    return PermissionGate(
      permission: 'audit.view',
      child: ListView.separated(
        padding: const EdgeInsets.all(AppSpacing.md),
        itemCount: _entries.length + 1,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
        itemBuilder: (context, index) {
          if (index == 0) {
            return Card(
              child: ListTile(
                leading: Icon(Icons.verified_rounded, color: semantic.success),
                title: const Text('Append-Only Compliance Audit Log'),
                subtitle: const Text(
                  'Every privileged Edge Function mutation writes an immutable record with actor, IP, device, and old/new diffs.',
                ),
              ),
            );
          }
          final item = _entries[index - 1];
          return Card(
            child: ListTile(
              title: Row(
                children: [
                  Expanded(
                    child: Text(
                      item.action,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    item.timestamp,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  '${item.summary}\nActor: ${item.actor} • fn: ${item.edgeFunction} • IP: ${item.ipAddress}',
                ),
              ),
              isThreeLine: true,
            ),
          );
        },
      ),
    );
  }
}
