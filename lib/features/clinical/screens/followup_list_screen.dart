import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:helpster_care/app/router/app_router.dart';
import 'package:helpster_care/app/theme/radius.dart';
import 'package:helpster_care/app/theme/spacing.dart';
import 'package:helpster_care/app/theme/theme_extensions.dart';
import 'package:helpster_care/features/clinical/controllers/followup_controller.dart';
import 'package:helpster_care/features/clinical/providers/treatment_providers.dart';
import 'package:helpster_care/features/clinical/widgets/followup_card.dart';
import 'package:helpster_care/features/patients/controllers/patient_list_controller.dart';
import 'package:helpster_care/shared/models/patient.dart';
import 'package:helpster_care/shared/widgets/widgets.dart';

/// Follow-up visits screen (shell-embedded — no duplicate AppBar).
///
/// Automatically selects the first available patient when opened from the main
/// drawer without a `patientId` query param so users never hit a dead end, and
/// lets clinicians switch between authorized patients via horizontal chips.
class FollowupListScreen extends ConsumerStatefulWidget {
  const FollowupListScreen({super.key, this.patientId});

  /// Optional patient ID to scope follow-ups to a single patient.
  final String? patientId;

  @override
  ConsumerState<FollowupListScreen> createState() => _FollowupListScreenState();
}

class _FollowupListScreenState extends ConsumerState<FollowupListScreen> {
  String? _selectedPatientId;
  Set<String> _selectedStatuses = <String>{};

  static const _statusOptions = <FilterChipOption>[
    FilterChipOption(label: 'Scheduled', value: 'SCHEDULED'),
    FilterChipOption(label: 'Completed', value: 'COMPLETED'),
    FilterChipOption(label: 'Missed', value: 'MISSED'),
    FilterChipOption(label: 'Cancelled', value: 'CANCELLED'),
  ];

  @override
  void initState() {
    super.initState();
    _selectedPatientId = widget.patientId;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.helpsterColors;
    final patientsAsync = ref.watch(patientListControllerProvider);
    final patients = patientsAsync.maybeWhen(
      data: (list) => list,
      orElse: () => const <Patient>[],
    );

    final activePatientId = _selectedPatientId ??
        (patients.isNotEmpty ? patients.first.id : null);

    if (activePatientId == null) {
      return EmptyState(
        title: 'No Patients Selected',
        subtitle: 'Register or open a patient case to track follow-up visits.',
        icon: Icons.event_repeat_outlined,
        actionLabel: 'Browse Patients',
        onAction: () => context.go(AppRoutes.patients),
      );
    }

    final followupsAsync = ref.watch(followupListProvider(activePatientId));

    return Column(
      children: <Widget>[
        // Compact header bar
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
                      'Patient Follow-ups',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Post-treatment visits & overdue reminders',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.refresh_rounded),
                tooltip: 'Refresh follow-ups',
                onPressed: () => ref.invalidate(followupListProvider),
              ),
            ],
          ),
        ),

        // Patient selector strip (prevents dead-end when opened from drawer)
        if (patients.isNotEmpty)
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              itemCount: patients.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, idx) {
                final p = patients[idx];
                final selected = p.id == activePatientId;
                return ChoiceChip(
                  label: Text(p.fullName),
                  selected: selected,
                  onSelected: (_) => setState(() => _selectedPatientId = p.id),
                );
              },
            ),
          ),

        // Status filter chips
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.md,
            AppSpacing.xs,
          ),
          child: FilterChips(
            label: 'Status',
            options: _statusOptions,
            selected: _selectedStatuses,
            onSelected: (selected) {
              setState(() => _selectedStatuses = selected);
            },
          ),
        ),

        // Summary bar
        AsyncValueWidget<List<Map<String, dynamic>>>(
          value: followupsAsync,
          loading: const SizedBox.shrink(),
          data: (followups) {
            final overdueCount = followups.where(_isOverdue).length;
            final scheduledCount =
                followups.where((f) => f['status'] == 'SCHEDULED').length;

            if (followups.isEmpty) return const SizedBox.shrink();

            return Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              margin: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                0,
                AppSpacing.md,
                AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: overdueCount > 0
                    ? theme.colorScheme.error.withValues(alpha: 0.1)
                    : theme.colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Row(
                children: <Widget>[
                  Icon(
                    Icons.summarize_outlined,
                    size: 18,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    '$scheduledCount scheduled',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (overdueCount > 0) ...<Widget>[
                    const SizedBox(width: AppSpacing.sm),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.error,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      child: Text(
                        '$overdueCount overdue',
                        style: TextStyle(
                          fontSize: 11,
                          color: theme.colorScheme.onError,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        ),

        // Follow-up list
        Expanded(
          child: AsyncValueWidget<List<Map<String, dynamic>>>(
            value: followupsAsync,
            data: (followups) {
              var filtered = followups.toList();
              if (_selectedStatuses.isNotEmpty) {
                filtered = filtered
                    .where(
                      (f) => _selectedStatuses
                          .contains(f['status'] as String? ?? ''),
                    )
                    .toList();
              }

              if (filtered.isEmpty) {
                return const EmptyState(
                  title: 'No follow-ups found',
                  subtitle:
                      'Follow-up visits will appear here once scheduled for this patient.',
                  icon: Icons.event_repeat_outlined,
                );
              }

              return RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(followupListProvider);
                },
                child: ListView.builder(
                  padding: const EdgeInsets.only(bottom: 88),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final f = filtered[index];
                    final followupDate = f['followup_date'] as String?;

                    return Opacity(
                      opacity: f['status'] == 'COMPLETED' ? 0.65 : 1.0,
                      child: FollowupCard(
                        patientName:
                            (f['patients'] as Map<String, dynamic>?)?['full_name']
                                as String? ??
                            f['patient_id'] as String? ??
                            'Unknown',
                        followupDate: followupDate != null
                            ? (DateTime.tryParse(followupDate) ?? DateTime.now())
                            : DateTime.now(),
                        status: f['status'] as String? ?? 'SCHEDULED',
                        doctorName: f['doctor_name'] as String?,
                        instructions: f['instructions'] as String?,
                        outcome: f['outcome'] as String?,
                        onTap: () => _showFollowupActions(f, semantic),
                      ),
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

  bool _isOverdue(Map<String, dynamic> followup) {
    if (followup['status'] != 'SCHEDULED') return false;
    final dateStr = followup['followup_date'] as String?;
    if (dateStr == null) return false;
    final date = DateTime.tryParse(dateStr);
    return date != null && date.isBefore(DateTime.now());
  }

  void _showFollowupActions(
    Map<String, dynamic> followup,
    HelpsterColors semantic,
  ) {
    final id = followup['id'] as String? ?? '';
    final status = followup['status'] as String? ?? '';
    final outcome = followup['outcome'] as String?;
    final errorColor = Theme.of(context).colorScheme.error;

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            0,
            AppSpacing.md,
            AppSpacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Follow-up Actions',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              if (status == 'SCHEDULED') ...<Widget>[
                ListTile(
                  leading: Icon(
                    Icons.check_circle_outline_rounded,
                    color: semantic.success,
                  ),
                  title: const Text('Mark as Completed'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _completeFollowup(id);
                  },
                ),
                ListTile(
                  leading: Icon(
                    Icons.event_repeat_rounded,
                    color: semantic.warning,
                  ),
                  title: const Text('Reschedule'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _rescheduleFollowup(id);
                  },
                ),
              ],
              if (outcome != null && outcome.isNotEmpty) ...<Widget>[
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.notes_rounded),
                  title: const Text('Outcome'),
                  subtitle: Text(outcome),
                ),
              ],
              ListTile(
                leading: Icon(Icons.close_rounded, color: errorColor),
                title: const Text('Cancel Follow-up'),
                onTap: () {
                  Navigator.pop(ctx);
                  _cancelFollowup(id);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _completeFollowup(String id) async {
    final outcomeController = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Complete Follow-up'),
        content: TextField(
          controller: outcomeController,
          decoration: const InputDecoration(
            labelText: 'Outcome / Clinical Notes',
            border: OutlineInputBorder(),
          ),
          maxLines: 3,
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, outcomeController.text),
            child: const Text('Complete'),
          ),
        ],
      ),
    );
    outcomeController.dispose();

    if (result == null) return;
    final success = await ref
        .read(followupControllerProvider.notifier)
        .completeFollowup(id, result, null);
    if (!mounted) return;
    final semantic = context.helpsterColors;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success ? 'Follow-up completed' : 'Failed to complete follow-up',
        ),
        backgroundColor:
            success ? semantic.success : Theme.of(context).colorScheme.error,
      ),
    );
  }

  Future<void> _rescheduleFollowup(String id) async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 7)),
      firstDate: DateTime.now(),
      lastDate: DateTime(2035),
    );
    if (date == null) return;
    final success = await ref
        .read(followupControllerProvider.notifier)
        .rescheduleFollowup(id, date);
    if (!mounted) return;
    final semantic = context.helpsterColors;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success ? 'Follow-up rescheduled' : 'Failed to reschedule follow-up',
        ),
        backgroundColor:
            success ? semantic.success : Theme.of(context).colorScheme.error,
      ),
    );
  }

  Future<void> _cancelFollowup(String id) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Cancel Follow-up',
      message: 'Are you sure you want to cancel this scheduled follow-up?',
      confirmLabel: 'Cancel Follow-up',
      isDestructive: true,
    );
    if (confirmed != true) return;
    final success = await ref
        .read(followupControllerProvider.notifier)
        .completeFollowup(id, 'Cancelled', null);
    if (!mounted) return;
    if (success) {
      ref.invalidate(followupListProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Follow-up cancelled'),
          backgroundColor: context.helpsterColors.warning,
        ),
      );
    }
  }
}
