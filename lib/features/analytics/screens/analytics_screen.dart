import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:helpster_care/app/theme/spacing.dart';
import 'package:helpster_care/app/theme/theme_extensions.dart';
import 'package:helpster_care/core/services/tenant_context_provider.dart';
import 'package:helpster_care/shared/widgets/hospital_pavilion_banner.dart';
import 'package:helpster_care/shared/widgets/permission_gate.dart';
import 'package:helpster_care/shared/widgets/striped_capsule_chart.dart';

import 'package:helpster_care/features/dashboard/providers/dashboard_provider.dart';

/// Analytics & Tenant Quota Dashboard using tactile striped charts (AGENTS.md §4 & §8).
class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appCtx = ref.watch(appContextProvider);
    final metrics = ref.watch(dashboardControllerProvider).asData?.value;
    final tenant = appCtx.activeTenant;
    final theme = Theme.of(context);
    final semantic = context.helpsterColors;
    final aiUsageRatio = tenant.aiQuotaMonthly == 0
        ? 0.0
        : (tenant.aiCallsUsed / tenant.aiQuotaMonthly).clamp(0.0, 1.0);
    final storageRatio = tenant.storageQuotaMb == 0
        ? 0.0
        : (tenant.storageUsedMb / tenant.storageQuotaMb).clamp(0.0, 1.0);

    final dailySurgeries = metrics?.surgeriesByDay ?? const [];
    final chartData = dailySurgeries.isEmpty
        ? const <StripedBarDatum>[]
        : dailySurgeries
            .asMap()
            .entries
            .map(
              (entry) => StripedBarDatum(
                label: entry.value.day.length >= 10
                    ? entry.value.day.substring(5)
                    : entry.value.day,
                value: entry.value.count.toDouble(),
                highlighted: entry.key == dailySurgeries.length - 1,
              ),
            )
            .toList();

    return PermissionGate(
      permission: 'analytics.view',
      child: ListView(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        children: [
          HospitalPavilionBanner(
            tenant: tenant,
            hospital: appCtx.activeHospital,
            roleCode: appCtx.activeRoleCode,
          ),
          const SizedBox(height: AppSpacing.md),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Clinical Throughput & Case Outcomes',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Total Patients: ${metrics?.totalPatients ?? 0} • Active Treatments: ${metrics?.activeTreatments ?? 0}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    if (chartData.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        child: Center(
                          child: Text(
                            'No clinical outcomes recorded yet. Trend bars will populate automatically as cases are completed.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      )
                    else
                      StripedCapsuleChart(data: chartData),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tenant AI & Private Storage Quotas',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Monthly AI Copilot Quota'),
                        Text(
                          '${tenant.aiCallsUsed} / ${tenant.aiQuotaMonthly} calls',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: semantic.aiAccent,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    StripedProgressBar(
                      progress: aiUsageRatio,
                      fillColor: semantic.aiAccent,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Private Medical Storage Usage'),
                        Text(
                          '${tenant.storageUsedMb} MB / ${tenant.storageQuotaMb} MB',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: semantic.info,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    StripedProgressBar(
                      progress: storageRatio,
                      fillColor: semantic.info,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
