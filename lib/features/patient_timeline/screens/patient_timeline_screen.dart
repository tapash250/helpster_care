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
  final ctx = ref.watch(appContextProvider);
  const items = <TimelineEventItem>[
    TimelineEventItem(
      id: 'tl-1',
      hospitalId: 'hosp-dhaka-01',
      patientCode: 'PAT-2026-000101',
      patientName: 'Rahim Uddin',
      eventType: 'APPROVAL',
      description: 'Charity surgery grant approved (BDT 85,000) after medical board review.',
      actorName: 'Admin Zahidul Islam',
      timestamp: 'Today, 09:42',
    ),
    TimelineEventItem(
      id: 'tl-2',
      hospitalId: 'hosp-dhaka-01',
      patientCode: 'PAT-2026-000101',
      patientName: 'Rahim Uddin',
      eventType: 'OT_SCHEDULED',
      description: 'Scheduled in OT-1 for Laparoscopic Cholecystectomy with Dr. Tapash Paul.',
      actorName: 'Dr. Tapash Paul',
      timestamp: 'Today, 10:15',
    ),
    TimelineEventItem(
      id: 'tl-3',
      hospitalId: 'hosp-ctg-02',
      patientCode: 'PAT-2026-000108',
      patientName: 'Sumaiya Akter',
      eventType: 'DOCUMENT_UPLOAD',
      description: 'Uploaded encrypted Chest X-Ray & CBC lab report (OCR verification pending).',
      actorName: 'Field Officer Tanvir',
      timestamp: 'Yesterday, 16:30',
    ),
    TimelineEventItem(
      id: 'tl-4',
      hospitalId: 'hosp-sylhet-03',
      patientCode: 'PAT-2026-000112',
      patientName: 'Abdul Karim',
      eventType: 'FOLLOWUP',
      description:
          '14-day post-discharge follow-up completed; wound healing well.',
      actorName: 'Dr. Nusrat Jahan',
      timestamp: 'Yesterday, 11:20',
    ),
  ];

  return ctx.isSuperAdmin
      ? items
      : items.where((i) => i.hospitalId == ctx.activeHospitalId).toList();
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
