import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:helpster_care/app/theme/radius.dart';
import 'package:helpster_care/app/theme/spacing.dart';
import 'package:helpster_care/app/theme/theme_extensions.dart';
import 'package:helpster_care/features/clinical/controllers/ot_controller.dart';
import 'package:helpster_care/features/clinical/providers/treatment_providers.dart';
import 'package:helpster_care/shared/widgets/widgets.dart';

/// OT Schedule screen (shell-embedded — no nested AppBar), with responsive
/// Wrap legend, semantic theme colors, and safe state updates.
class OTScheduleScreen extends ConsumerStatefulWidget {
  const OTScheduleScreen({super.key});

  @override
  ConsumerState<OTScheduleScreen> createState() => _OTScheduleScreenState();
}

class _OTScheduleScreenState extends ConsumerState<OTScheduleScreen> {
  String? _hospitalId;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.helpsterColors;
    final schedulesAsync = ref.watch(otScheduleListProvider(_hospitalId));
    final scheduleCount = schedulesAsync.maybeWhen(
      data: (list) => list.length,
      orElse: () => 0,
    );

    return Column(
      children: <Widget>[
        // Compact header bar (no nested AppBar)
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.xs,
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Operating Theatre Schedule',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Today · ${_todayDate()} · $scheduleCount surger${scheduleCount == 1 ? 'y' : 'ies'}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.refresh_rounded),
                tooltip: 'Refresh OT schedules',
                onPressed: () => ref.invalidate(otScheduleListProvider),
              ),
            ],
          ),
        ),

        // Responsive status legend (Wrap prevents narrow-screen overflow)
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.xs,
              children: <Widget>[
                _LegendDot(color: semantic.brandTeal, label: 'In Progress'),
                _LegendDot(color: semantic.info, label: 'Scheduled'),
                _LegendDot(color: semantic.success, label: 'Completed'),
                _LegendDot(color: theme.colorScheme.error, label: 'Cancelled'),
              ],
            ),
          ),
        ),

        const Divider(height: 1),

        // OT schedule list
        Expanded(
          child: AsyncValueWidget<List<Map<String, dynamic>>>(
            value: schedulesAsync,
            data: (schedules) {
              if (schedules.isEmpty) {
                return const EmptyState(
                  title: 'No OT schedules',
                  subtitle:
                      'There are no scheduled surgeries for today or upcoming.',
                  icon: Icons.schedule_rounded,
                );
              }

              return RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(otScheduleListProvider);
                },
                child: ListView.separated(
                  padding: const EdgeInsets.only(
                    top: AppSpacing.sm,
                    bottom: 88,
                  ),
                  itemCount: schedules.length,
                  separatorBuilder: (_, _) =>
                      const Divider(height: 1, indent: AppSpacing.md),
                  itemBuilder: (context, index) {
                    final s = schedules[index];
                    final patient = s['patients'] as Map<String, dynamic>?;
                    final theatre =
                        s['operating_theatres'] as Map<String, dynamic>?;
                    final status = s['status'] as String? ?? 'SCHEDULED';
                    final scheduledStart = s['scheduled_start'] as String?;

                    return _OTScheduleItem(
                      patientName:
                          patient?['full_name'] as String? ?? 'Unknown',
                      patientId: patient?['patient_id'] as String? ?? '',
                      procedure: s['procedure'] as String? ?? 'No procedure',
                      theatreRoom: theatre?['theatre_room'] as String?,
                      scheduledStart: scheduledStart != null
                          ? DateTime.tryParse(scheduledStart)
                          : null,
                      scheduledEnd: s['scheduled_end'] != null
                          ? DateTime.tryParse(s['scheduled_end'] as String)
                          : null,
                      status: status,
                      primarySurgeon: s['primary_surgeon_name'] as String?,
                      onStart: status == 'SCHEDULED'
                          ? () => _startOT(s['id'] as String)
                          : null,
                      onComplete: status == 'IN_PROGRESS'
                          ? () => _completeOT(s['id'] as String)
                          : null,
                      onCancel:
                          status != 'COMPLETED' && status != 'CANCELLED'
                              ? () => _cancelOT(s['id'] as String)
                              : null,
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  String _todayDate() {
    final now = DateTime.now();
    const days = <String>['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
    const months = <String>[
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${days[now.weekday % 7]}, ${now.day} ${months[now.month - 1]} ${now.year}';
  }

  Future<void> _startOT(String scheduleId) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Start Surgery',
      message: 'Mark this OT slot as in-progress?',
      confirmLabel: 'Start',
    );
    if (confirmed != true) return;
    final success =
        await ref.read(otControllerProvider.notifier).startOT(scheduleId);
    if (!mounted) return;
    final semantic = context.helpsterColors;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success ? 'OT marked as in-progress' : 'Failed to start OT',
        ),
        backgroundColor:
            success ? semantic.success : Theme.of(context).colorScheme.error,
      ),
    );
  }

  Future<void> _completeOT(String scheduleId) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Complete Surgery',
      message: 'Mark this OT slot as completed?',
      confirmLabel: 'Complete',
    );
    if (confirmed != true) return;
    final success =
        await ref.read(otControllerProvider.notifier).completeOT(scheduleId);
    if (!mounted) return;
    final semantic = context.helpsterColors;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success ? 'OT marked as completed' : 'Failed to complete OT',
        ),
        backgroundColor:
            success ? semantic.success : Theme.of(context).colorScheme.error,
      ),
    );
  }

  Future<void> _cancelOT(String scheduleId) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Cancel Surgery',
      message: 'Are you sure you want to cancel this scheduled OT?',
      confirmLabel: 'Cancel Surgery',
      isDestructive: true,
    );
    if (confirmed != true) return;
    final success = await ref
        .read(otControllerProvider.notifier)
        .cancelOT(scheduleId, 'Cancelled by clinician');
    if (!mounted) return;
    final semantic = context.helpsterColors;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(success ? 'OT cancelled' : 'Failed to cancel OT'),
        backgroundColor:
            success ? semantic.warning : Theme.of(context).colorScheme.error,
      ),
    );
  }
}

class _OTScheduleItem extends StatelessWidget {
  const _OTScheduleItem({
    required this.patientName,
    required this.patientId,
    required this.procedure,
    this.theatreRoom,
    this.scheduledStart,
    this.scheduledEnd,
    required this.status,
    this.primarySurgeon,
    this.onStart,
    this.onComplete,
    this.onCancel,
  });

  final String patientName;
  final String patientId;
  final String procedure;
  final String? theatreRoom;
  final DateTime? scheduledStart;
  final DateTime? scheduledEnd;
  final String status;
  final String? primarySurgeon;
  final VoidCallback? onStart;
  final VoidCallback? onComplete;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.helpsterColors;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            SizedBox(
              width: 54,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    _formatTime(scheduledStart),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (scheduledEnd != null)
                    Text(
                      _formatTime(scheduledEnd),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(
              width: 24,
              child: Column(
                children: <Widget>[
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _statusColor(context, status),
                    ),
                  ),
                  Expanded(
                    child: Container(
                      width: 2,
                      color: theme.dividerColor.withValues(alpha: 0.3),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Card(
                margin: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              patientName,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 6),
                          StatusBadge(label: status, small: true),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(procedure, style: theme.textTheme.bodyMedium),
                      if (theatreRoom != null || primarySurgeon != null) ...<Widget>[
                        const SizedBox(height: 2),
                        Text(
                          <String>[
                            if (theatreRoom != null) 'Room $theatreRoom',
                            ?primarySurgeon,
                          ].join(' · '),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                      if (onStart != null ||
                          onComplete != null ||
                          onCancel != null)
                        Padding(
                          padding: const EdgeInsets.only(top: AppSpacing.sm),
                          child: Wrap(
                            spacing: AppSpacing.xs,
                            runSpacing: AppSpacing.xs,
                            children: <Widget>[
                              if (onStart != null)
                                _ActionChip(
                                  label: 'Start',
                                  icon: Icons.play_arrow_rounded,
                                  color: semantic.brandTeal,
                                  onTap: onStart!,
                                ),
                              if (onComplete != null)
                                _ActionChip(
                                  label: 'Complete',
                                  icon: Icons.check_rounded,
                                  color: semantic.success,
                                  onTap: onComplete!,
                                ),
                              if (onCancel != null)
                                _ActionChip(
                                  label: 'Cancel',
                                  icon: Icons.close_rounded,
                                  color: theme.colorScheme.error,
                                  onTap: onCancel!,
                                ),
                            ],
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
    );
  }

  Color _statusColor(BuildContext context, String status) {
    final semantic = context.helpsterColors;
    switch (status.toUpperCase()) {
      case 'IN_PROGRESS':
        return semantic.brandTeal;
      case 'COMPLETED':
        return semantic.success;
      case 'CANCELLED':
        return Theme.of(context).colorScheme.error;
      default:
        return semantic.info;
    }
  }

  String _formatTime(DateTime? dt) {
    if (dt == null) return '--:--';
    return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }
}

class _ActionChip extends StatelessWidget {
  const _ActionChip({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          color: color.withValues(alpha: 0.12),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
