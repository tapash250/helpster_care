import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:helpster_care/app/theme/spacing.dart';
import 'package:helpster_care/features/clinical/models/treatment_filter.dart';
import 'package:helpster_care/features/clinical/providers/treatment_providers.dart';
import 'package:helpster_care/features/clinical/routes/treatment_routes.dart';
import 'package:helpster_care/features/clinical/widgets/treatment_card.dart';
import 'package:helpster_care/shared/widgets/widgets.dart';

/// Treatments list screen (shell-embedded — no duplicate AppBar or FAB).
class TreatmentListScreen extends ConsumerStatefulWidget {
  const TreatmentListScreen({super.key, this.patientId});

  /// Optional patient ID to scope the list to a single patient.
  final String? patientId;

  @override
  ConsumerState<TreatmentListScreen> createState() =>
      _TreatmentListScreenState();
}

class _TreatmentListScreenState extends ConsumerState<TreatmentListScreen> {
  final _searchController = TextEditingController();
  TreatmentFilter _filter = const TreatmentFilter();
  Set<String> _selectedStatuses = <String>{};
  String? _selectedType;

  static const _statusOptions = <FilterChipOption>[
    FilterChipOption(label: 'Active', value: 'ACTIVE'),
    FilterChipOption(label: 'Discharged', value: 'DISCHARGED'),
    FilterChipOption(label: 'Cancelled', value: 'CANCELLED'),
  ];

  static const _typeOptions = <FilterChipOption>[
    FilterChipOption(label: 'All Types', value: ''),
    FilterChipOption(label: 'Conservative', value: 'CONSERVATIVE'),
    FilterChipOption(label: 'Surgical', value: 'SURGICAL'),
  ];

  @override
  void initState() {
    super.initState();
    if (widget.patientId != null) {
      _filter = _filter.copyWith(patientId: widget.patientId);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _applyFilter() {
    setState(() {
      _filter = _filter.copyWith(
        searchQuery: _searchController.text.trim(),
        status: _selectedStatuses.toList(),
        treatmentType: _selectedType != null && _selectedType!.isNotEmpty
            ? _selectedType
            : null,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final treatmentsAsync = ref.watch(treatmentListProvider(_filter));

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
                      'Treatments & Surgical Care',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Conservative plans, surgeries, and admissions',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.event_note_outlined),
                tooltip: 'OT Schedule',
                onPressed: () => context.go('/ot-schedule'),
              ),
              IconButton(
                icon: const Icon(Icons.refresh_rounded),
                tooltip: 'Refresh treatments',
                onPressed: () => ref.invalidate(treatmentListProvider),
              ),
            ],
          ),
        ),

        // Search bar
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.md,
            0,
          ),
          child: SearchField(
            hint: 'Search treatments or diagnoses...',
            controller: _searchController,
            onChanged: (_) => _applyFilter(),
            onSubmitted: (_) => _applyFilter(),
          ),
        ),

        // Filter chips
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            AppSpacing.xs,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              FilterChips(
                label: 'Status',
                options: _statusOptions,
                selected: _selectedStatuses,
                onSelected: (selected) {
                  setState(() => _selectedStatuses = selected);
                  _applyFilter();
                },
              ),
              const SizedBox(height: AppSpacing.xs),
              FilterChips(
                label: 'Type',
                options: _typeOptions,
                selected: _selectedType != null
                    ? <String>{_selectedType!}
                    : const <String>{''},
                allowMultiple: false,
                onSelected: (selected) {
                  setState(() {
                    _selectedType =
                        selected.contains('') ? null : selected.first;
                  });
                  _applyFilter();
                },
              ),
            ],
          ),
        ),

        // Treatment list
        Expanded(
          child: AsyncValueWidget<List<Map<String, dynamic>>>(
            value: treatmentsAsync,
            data: (treatments) => _TreatmentListView(
              treatments: treatments,
              onRefresh: () =>
                  ref.refresh(treatmentListProvider(_filter).future),
            ),
          ),
        ),
      ],
    );
  }
}

class _TreatmentListView extends StatelessWidget {
  const _TreatmentListView({
    required this.treatments,
    required this.onRefresh,
  });

  final List<Map<String, dynamic>> treatments;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    if (treatments.isEmpty) {
      return EmptyState(
        title: 'No treatments found',
        subtitle: 'Create a new conservative or surgical treatment plan.',
        icon: Icons.medical_services_outlined,
        actionLabel: 'New Treatment',
        onAction: () => context.push(ClinicalRoutes.treatmentCreate),
      );
    }

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.builder(
        padding: const EdgeInsets.only(top: AppSpacing.xs, bottom: 96),
        itemCount: treatments.length,
        itemBuilder: (context, index) {
          final t = treatments[index];
          final patient = t['patients'] as Map<String, dynamic>?;
          final hospital = t['hospitals'] as Map<String, dynamic>?;

          return TreatmentCard(
            patientName: patient?['full_name'] as String? ?? 'Unknown',
            patientId: patient?['patient_id'] as String? ?? '',
            treatmentType: t['treatment_type'] as String? ?? '',
            status: t['status'] as String? ?? 'ACTIVE',
            hospitalName: hospital?['name'] as String?,
            diagnosis: t['diagnosis'] as String?,
            admissionDate: t['admission_date'] != null
                ? DateTime.tryParse(t['admission_date'] as String)
                : null,
            onTap: () => context.push(
              ClinicalRoutes.treatmentDetail(t['id'] as String),
            ),
          );
        },
      ),
    );
  }
}
