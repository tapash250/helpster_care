import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:helpster_care/app/theme/spacing.dart';
import 'package:helpster_care/app/theme/theme_extensions.dart';
import 'package:helpster_care/core/services/tenant_context_provider.dart';
import 'package:helpster_care/shared/widgets/hospital_pavilion_banner.dart';
import 'package:helpster_care/shared/widgets/permission_gate.dart';
import 'package:helpster_care/shared/widgets/striped_capsule_chart.dart';

/// Analytics & Tenant Quota Dashboard using tactile striped charts (AGENTS.md §4 & §8).
class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  static const List<StripedBarDatum> _monthlyOutcomes = <StripedBarDatum>[
    StripedBarDatum(label: 'Jul', value: 42),
    StripedBarDatum(label: 'Aug', value: 55),
    StripedBarDatum(label: 'Sep', value: 49),
    StripedBarDatum(label: 'Oct', value: 64),
    StripedBarDatum(label: 'Nov', value: 71),
    StripedBarDatum(label: 'Dec', value: 84, highlighted: true),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appCtx = ref.watch(appContextProvider);
    final tenant = appCtx.activeTenant;
    final theme = Theme.of(context);
    final semantic = context.helpsterColors;
    final aiUsageRatio = tenant.aiQuotaMonthly == 0
        ? 0.0
        : tenant.aiCallsUsed / tenant.aiQuotaMonthly;
    final storageRatio = tenant.storageQuotaMb == 0
        ? 0.0
        : tenant.storageUsedMb / tenant.storageQuotaMb;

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
                      '6-Month Treated & Discharged Cases',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Materialized cache snapshot • Avg LOS 4.2 days • Approval SLA 6.5 hrs',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    const StripedCapsuleChart(data: _monthlyOutcomes),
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
