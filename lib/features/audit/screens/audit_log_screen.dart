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

  static const List<AuditLogEntry> _entries = <AuditLogEntry>[];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final semantic = context.helpsterColors;

    return PermissionGate(
      permission: 'audit.view',
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Card(
            child: ListTile(
              leading: Icon(Icons.verified_rounded, color: semantic.success),
              title: const Text('Append-Only Compliance Audit Log'),
              subtitle: const Text(
                'Every privileged action writes an immutable record with actor, timestamp, and change metadata.',
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (_entries.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 36),
              child: Column(
                children: [
                  Icon(
                    Icons.policy_outlined,
                    size: 48,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'No Audit Events Yet',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Compliance audit events will appear here as your team records clinical, approval, or payment actions.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            )
          else
            ..._entries.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Card(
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
                ),
              ),
            ),
        ],
      ),
    );
  }
}
