import 'package:material_ui/material_ui.dart';

import 'package:helpster_care/app/theme/radius.dart';
import 'package:helpster_care/app/theme/spacing.dart';
import 'package:helpster_care/app/theme/theme_extensions.dart';
import 'package:helpster_care/core/services/tenant_context_provider.dart';
import 'package:helpster_care/shared/widgets/striped_capsule_chart.dart';

/// Partner hospital header banner with live bed/ICU metrics & context switch
/// action (AGENTS.md §8 — HospitalPavilionBannerView).
class HospitalPavilionBanner extends StatelessWidget {
  const HospitalPavilionBanner({
    super.key,
    required this.tenant,
    required this.hospital,
    required this.roleCode,
    this.onSwitchTap,
  });

  final TenantOption tenant;
  final HospitalOption hospital;
  final String roleCode;
  final VoidCallback? onSwitchTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.helpsterColors;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Icon(
                    Icons.local_hospital_rounded,
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        hospital.name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${tenant.name} • ${hospital.division} • $roleCode',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                if (onSwitchTap != null)
                  OutlinedButton.icon(
                    onPressed: onSwitchTap,
                    icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                    label: const Text('Switch'),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: _MiniStat(
                    label: 'Bed Occupancy',
                    value:
                        '${hospital.occupiedBeds}/${hospital.totalBeds} (${(hospital.occupancyRate * 100).round()}%)',
                    color: theme.colorScheme.primary,
                  ),
                ),
                Expanded(
                  child: _MiniStat(
                    label: 'Available Beds',
                    value: '${hospital.availableBeds}',
                    color: semantic.success,
                  ),
                ),
                Expanded(
                  child: _MiniStat(
                    label: 'Open ICU',
                    value: '${hospital.openIcuBeds}',
                    color: semantic.icuLock,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            StripedProgressBar(progress: hospital.occupancyRate),
          ],
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }
}
