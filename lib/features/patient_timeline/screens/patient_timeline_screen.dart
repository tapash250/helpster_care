import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:helpster_care/app/theme/spacing.dart';
import 'package:helpster_care/app/theme/theme_extensions.dart';
import 'package:helpster_care/core/services/tenant_context_provider.dart';
import 'package:helpster_care/shared/widgets/empty_state.dart';

/// Immutable operational timeline event (separate from compliance audit logs).
@immutable
class TimelineEventItem {
  const TimelineEventItem({
    required this.id,
    required this.hospitalId,
    required this.patientCode,
    required this.patientName,
    required this.eventType,
    required this.description,
    required this.actorName,
    required this.timestamp,
  });

  final String id;
  final String hospitalId;
  final String patientCode;
  final String patientName;
  final String eventType;
  final String description;
  final String actorName;
  final String timestamp;
}

final patientTimelineProvider = Provider<List<TimelineEventItem>>((ref) {
  ref.watch(appContextProvider);
  return const <TimelineEventItem>[];
});

/// Append-only operational Patient Timeline screen (AGENTS.md §4).
class PatientTimelineScreen extends ConsumerWidget {
  const PatientTimelineScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final events = ref.watch(patientTimelineProvider);
    final theme = Theme.of(context);
    final semantic = context.helpsterColors;

    if (events.isEmpty) {
      return const EmptyState(
        title: 'No Timeline Events',
        subtitle: 'Operational events for your hospital will appear here.',
        icon: Icons.timeline_rounded,
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.md),
      itemCount: events.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (context, idx) {
        final ev = events[idx];
        return Card(
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: semantic.info.withValues(alpha: 0.16),
              child: Icon(Icons.timeline_rounded, color: semantic.info),
            ),
            title: Text(
              '${ev.patientCode} • ${ev.patientName}',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            subtitle: Text(
              '${ev.eventType}: ${ev.description}\nBy ${ev.actorName} • ${ev.timestamp}',
            ),
            isThreeLine: true,
          ),
        );
      },
    );
  }
}
