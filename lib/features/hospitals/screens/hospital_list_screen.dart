import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:helpster_care/app/theme/spacing.dart';
import 'package:helpster_care/core/services/tenant_context_provider.dart';
import 'package:helpster_care/features/hospitals/models/hospital_filter.dart';
import 'package:helpster_care/features/hospitals/providers/hospital_list_provider.dart';
import 'package:helpster_care/features/hospitals/routes/hospital_routes.dart';
import 'package:helpster_care/features/hospitals/states/hospital_state.dart';
import 'package:helpster_care/features/hospitals/widgets/hospital_card.dart';
import 'package:helpster_care/shared/models/hospital.dart';
import 'package:helpster_care/shared/widgets/empty_state.dart';
import 'package:helpster_care/shared/widgets/error_banner.dart';
import 'package:helpster_care/shared/widgets/search_field.dart';

/// Hospital directory screen (shell-embedded — no duplicate AppBar or FAB).
///
/// Enforces hospital-scoped ReBAC visibility: non-Super Admin roles see only
/// their assigned partner hospital facility.
class HospitalListScreen extends ConsumerStatefulWidget {
  const HospitalListScreen({super.key});

  @override
  ConsumerState<HospitalListScreen> createState() => _HospitalListScreenState();
}

class _HospitalListScreenState extends ConsumerState<HospitalListScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(hospitalListControllerProvider.notifier).loadHospitals();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(hospitalListControllerProvider);
    final appCtx = ref.watch(appContextProvider);
    final theme = Theme.of(context);

    // Enforce ReBAC hospital isolation in presentation layer as defense-in-depth.
    final visibleHospitals = appCtx.isSuperAdmin
        ? state.hospitals
        : state.hospitals
              .where(
                (h) =>
                    h.id == appCtx.activeHospitalId ||
                    h.name.toLowerCase() ==
                        appCtx.activeHospital.name.toLowerCase(),
              )
              .toList();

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
                      'Partner Hospitals & Beds',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      appCtx.isSuperAdmin
                          ? 'Super Admin · All ${visibleHospitals.length} partner facilities'
                          : 'Scoped to ${appCtx.activeHospital.name}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.refresh_rounded),
                tooltip: 'Refresh hospitals',
                onPressed: () =>
                    ref.read(hospitalListControllerProvider.notifier).refresh(),
              ),
            ],
          ),
        ),

        // ── Search field ────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.md,
            AppSpacing.sm,
          ),
          child: SearchField(
            hint: 'Search hospitals by name or division...',
            controller: _searchController,
            onChanged: (query) {
              ref
                  .read(hospitalListControllerProvider.notifier)
                  .search(query);
            },
          ),
        ),

        // ── Sort chips ──────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Row(
            children: <Widget>[
              _SortChip(
                label: 'Name',
                selected: state.filter.sortBy == 'name',
                ascending: state.filter.sortAscending,
                onTap: () => ref
                    .read(hospitalListControllerProvider.notifier)
                    .sortBy('name'),
              ),
              const SizedBox(width: AppSpacing.sm),
              _SortChip(
                label: 'Recent',
                selected: state.filter.sortBy == 'updated_at',
                ascending: state.filter.sortAscending,
                onTap: () => ref
                    .read(hospitalListControllerProvider.notifier)
                    .sortBy('updated_at'),
              ),
              const Spacer(),
              if (state.filter.isActive)
                TextButton(
                  onPressed: () {
                    _searchController.clear();
                    ref
                        .read(hospitalListControllerProvider.notifier)
                        .loadHospitals(filter: const HospitalFilter());
                  },
                  child: const Text('Clear filters'),
                ),
            ],
          ),
        ),

        // ── Content ─────────────────────────────────────────────
        Expanded(
          child: _buildContent(
            state: state,
            visibleHospitals: visibleHospitals,
            canCreate: appCtx.hasPermission('hospital.create'),
          ),
        ),
      ],
    );
  }

  Widget _buildContent({
    required HospitalListState state,
    required List<Hospital> visibleHospitals,
    required bool canCreate,
  }) {
    if (state.isLoading && !state.hasData) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.error != null && !state.hasData) {
      return ErrorBanner(
        message: state.error!,
        onRetry: () =>
            ref.read(hospitalListControllerProvider.notifier).refresh(),
      );
    }

    if (visibleHospitals.isEmpty) {
      if (state.filter.searchQuery.isNotEmpty) {
        return EmptyState(
          title: 'No Matching Hospitals',
          subtitle: 'No hospitals match "${state.filter.searchQuery}".',
          icon: Icons.search_off_rounded,
          actionLabel: 'Clear Search',
          onAction: () {
            _searchController.clear();
            ref
                .read(hospitalListControllerProvider.notifier)
                .loadHospitals(filter: const HospitalFilter());
          },
        );
      }
      return EmptyState(
        title: 'No Hospitals in Scope',
        subtitle: canCreate
            ? 'Add your first partner hospital to manage wards and beds.'
            : 'No hospital facility is assigned to your current account.',
        icon: Icons.local_hospital_outlined,
        actionLabel: canCreate ? 'Add Hospital' : null,
        onAction: canCreate ? () => context.push(HospitalRoutes.create) : null,
      );
    }

    return RefreshIndicator(
      onRefresh: () =>
          ref.read(hospitalListControllerProvider.notifier).refresh(),
      child: ListView.builder(
        padding: const EdgeInsets.only(top: AppSpacing.sm, bottom: 96),
        itemCount: visibleHospitals.length,
        itemBuilder: (context, index) {
          final hospital = visibleHospitals[index];
          return HospitalCard(
            hospital: hospital,
            onTap: () => context.push(HospitalRoutes.detailPath(hospital.id)),
          );
        },
      ),
    );
  }
}

class _SortChip extends StatelessWidget {
  const _SortChip({
    required this.label,
    required this.selected,
    required this.ascending,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool ascending;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: selected
          ? theme.colorScheme.secondaryContainer
          : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: selected
                      ? theme.colorScheme.onSecondaryContainer
                      : theme.colorScheme.onSurfaceVariant,
                  fontWeight: selected ? FontWeight.w700 : null,
                ),
              ),
              if (selected) ...<Widget>[
                const SizedBox(width: 4),
                Icon(
                  ascending ? Icons.arrow_upward : Icons.arrow_downward,
                  size: 14,
                  color: theme.colorScheme.onSecondaryContainer,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
