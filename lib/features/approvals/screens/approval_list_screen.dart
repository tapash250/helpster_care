import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:helpster_care/app/theme/spacing.dart';
import 'package:helpster_care/features/approvals/models/approval_filter.dart';
import 'package:helpster_care/features/approvals/providers/approval_providers.dart';
import 'package:helpster_care/features/approvals/routes/approval_routes.dart';
import 'package:helpster_care/features/approvals/widgets/approval_card.dart';
import 'package:helpster_care/shared/widgets/widgets.dart';

/// Approvals Desk screen (shell-embedded — no duplicate AppBar).
class ApprovalListScreen extends ConsumerStatefulWidget {
  const ApprovalListScreen({super.key});

  @override
  ConsumerState<ApprovalListScreen> createState() => _ApprovalListScreenState();
}

class _ApprovalListScreenState extends ConsumerState<ApprovalListScreen> {
  ApprovalFilter _filter = const ApprovalFilter();
  Set<String> _selectedStates = <String>{};
  String? _selectedPriority;

  static const _stateOptions = <FilterChipOption>[
    FilterChipOption(label: 'Draft', value: 'DRAFT'),
    FilterChipOption(label: 'Submitted', value: 'SUBMITTED'),
    FilterChipOption(label: 'Under Review', value: 'UNDER_REVIEW'),
    FilterChipOption(label: 'Approved', value: 'APPROVED'),
    FilterChipOption(label: 'Rejected', value: 'REJECTED'),
  ];

  static const _priorityOptions = <FilterChipOption>[
    FilterChipOption(label: 'All', value: ''),
    FilterChipOption(label: 'Normal', value: 'NORMAL'),
    FilterChipOption(label: 'High', value: 'HIGH'),
    FilterChipOption(label: 'Urgent', value: 'URGENT'),
  ];

  void _applyFilter() {
    setState(() {
      _filter = _filter.copyWith(
        states: _selectedStates.toList(),
        priority: _selectedPriority != null && _selectedPriority!.isNotEmpty
            ? _selectedPriority
            : null,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final approvalsAsync = ref.watch(approvalListProvider(_filter));

    return Column(
      children: <Widget>[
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
                      'Charity Approvals Desk',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Separation-of-duties review queue',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.refresh_rounded),
                tooltip: 'Refresh approvals',
                onPressed: () => ref.invalidate(approvalListProvider),
              ),
            ],
          ),
        ),

        // Filter chips
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.md,
            0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              FilterChips(
                label: 'State',
                options: _stateOptions,
                selected: _selectedStates,
                onSelected: (selected) {
                  setState(() => _selectedStates = selected);
                  _applyFilter();
                },
              ),
              const SizedBox(height: AppSpacing.xs),
              FilterChips(
                label: 'Priority',
                options: _priorityOptions,
                selected: _selectedPriority != null
                    ? <String>{_selectedPriority!}
                    : const <String>{''},
                allowMultiple: false,
                onSelected: (selected) {
                  setState(() {
                    _selectedPriority =
                        selected.contains('') ? null : selected.first;
                  });
                  _applyFilter();
                },
              ),
            ],
          ),
        ),

        const SizedBox(height: AppSpacing.sm),

        // Approval list
        Expanded(
          child: AsyncValueWidget<List<Map<String, dynamic>>>(
            value: approvalsAsync,
            data: (approvals) {
              if (approvals.isEmpty) {
                return const EmptyState(
                  title: 'No approvals found',
                  subtitle: 'Submitted case approvals will appear here.',
                  icon: Icons.approval_outlined,
                );
              }

              return RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(approvalListProvider);
                },
                child: ListView.builder(
                  padding: const EdgeInsets.only(bottom: 96),
                  itemCount: approvals.length,
                  itemBuilder: (context, index) {
                    final a = approvals[index];
                    final patient = a['patients'] as Map<String, dynamic>?;

                    return ApprovalCard(
                      patientName:
                          patient?['full_name'] as String? ?? 'Unknown',
                      patientId: patient?['patient_id'] as String? ?? '',
                      currentState: a['current_state'] as String? ?? 'DRAFT',
                      priority: a['priority'] as String? ?? 'NORMAL',
                      submittedByName: a['submitted_by_name'] as String?,
                      createdAt: a['created_at'] != null
                          ? DateTime.tryParse(a['created_at'] as String)
                          : null,
                      onTap: () => context.push(
                        ApprovalRoutes.approvalDetail(a['id'] as String),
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
}
