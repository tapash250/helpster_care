import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:helpster_care/app/theme/animations.dart';
import 'package:helpster_care/app/theme/spacing.dart';
import 'package:helpster_care/app/theme/theme_extensions.dart';
import 'package:helpster_care/features/patients/controllers/patient_list_controller.dart';
import 'package:helpster_care/features/patients/routes/patient_routes.dart';
import 'package:helpster_care/features/patients/states/patient_list_state.dart';
import 'package:helpster_care/features/patients/widgets/patient_card.dart';
import 'package:helpster_care/shared/models/patient.dart';
import 'package:helpster_care/shared/widgets/async_value_widget.dart';
import 'package:helpster_care/shared/widgets/empty_state.dart';
import 'package:helpster_care/shared/widgets/filter_chips.dart';
import 'package:helpster_care/shared/widgets/search_field.dart';

/// Patient list screen (shell-embedded — no duplicate AppBar or duplicate FAB).
///
/// Uses [HelpsterAppShell]'s unified Top App Bar and contextual `+ New Patient`
/// FAB while providing instant search, status filter chips, and pull-to-refresh.
class PatientListScreen extends ConsumerStatefulWidget {
  const PatientListScreen({super.key});

  @override
  ConsumerState<PatientListScreen> createState() => _PatientListScreenState();
}

class _PatientListScreenState extends ConsumerState<PatientListScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.helpsterColors;
    final patientsAsync = ref.watch(patientListControllerProvider);
    final config = ref.watch(patientListConfigProvider);

    return Column(
      children: <Widget>[
        // ── Compact Page Header (no nested AppBar) ──────────────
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
                      'Patients & Case Intake',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      patientsAsync.maybeWhen(
                        data: (list) => '${list.length} cases in current scope',
                        orElse: () => 'Loading authorized patient records...',
                      ),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (config.filter.hasActiveFilter)
                IconButton(
                  icon: Icon(Icons.filter_list_off, color: semantic.brandTeal),
                  tooltip: 'Clear filters',
                  onPressed: () {
                    _searchController.clear();
                    ref
                        .read(patientListControllerProvider.notifier)
                        .clearFilters();
                  },
                ),
              IconButton(
                icon: const Icon(Icons.refresh_rounded),
                tooltip: 'Refresh patients',
                onPressed: () =>
                    ref.read(patientListControllerProvider.notifier).refresh(),
              ),
            ],
          ),
        ),

        // ── Search bar ──────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.md,
            AppSpacing.xs,
          ),
          child: SearchField(
            hint: 'Search by name, PAT ID, or national ID...',
            controller: _searchController,
            onChanged: (query) {
              ref
                  .read(patientListControllerProvider.notifier)
                  .setSearchQuery(query);
            },
          ),
        ),

        // ── Status filter chips ──────────────────────────────────
        Padding(
          padding: const EdgeInsets.only(
            left: AppSpacing.md,
            right: AppSpacing.md,
            bottom: AppSpacing.xs,
          ),
          child: FilterChips(
            label: 'Status',
            options: PatientStatusOption.all.entries
                .map((e) => FilterChipOption(label: e.value, value: e.key))
                .toList(),
            selected: config.filter.statusFilter,
            onSelected: (selected) {
              ref
                  .read(patientListControllerProvider.notifier)
                  .setStatusFilter(selected);
            },
          ),
        ),

        // ── Patient list ────────────────────────────────────────
        Expanded(
          child: RefreshIndicator(
            onRefresh: () =>
                ref.read(patientListControllerProvider.notifier).refresh(),
            child: AsyncValueWidget<List<Patient>>(
              value: patientsAsync,
              loading: const Center(child: CircularProgressIndicator()),
              data: (patients) {
                if (patients.isEmpty) {
                  if (config.filter.hasActiveFilter) {
                    return EmptyState(
                      title: 'No matching patients',
                      subtitle:
                          'Try adjusting your search or status filter criteria.',
                      icon: Icons.search_off_rounded,
                      actionLabel: 'Clear Filters',
                      onAction: () {
                        _searchController.clear();
                        ref
                            .read(patientListControllerProvider.notifier)
                            .clearFilters();
                      },
                    );
                  }
                  return EmptyState(
                    title: 'No patients yet',
                    subtitle:
                        'Tap + New Patient to register your first beneficiary.',
                    icon: Icons.person_add_outlined,
                    actionLabel: 'Register Patient',
                    onAction: () => context.push(PatientRoutes.create),
                  );
                }

                return AnimatedSwitcher(
                  duration: AppAnimation.medium,
                  child: ListView.builder(
                    key: ValueKey<String>(
                      '${patients.length}_${config.filter.hashCode}',
                    ),
                    padding: const EdgeInsets.only(
                      top: AppSpacing.xs,
                      bottom: 96,
                    ),
                    itemCount: patients.length,
                    itemBuilder: (context, index) {
                      return PatientCard(patient: patients[index]);
                    },
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
