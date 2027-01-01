import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:helpster_care/app/theme/spacing.dart';
import 'package:helpster_care/app/theme/theme_extensions.dart';
import 'package:helpster_care/core/services/tenant_context_provider.dart';
import 'package:helpster_care/shared/widgets/permission_gate.dart';

@immutable
class ReportExportPreset {
  const ReportExportPreset({
    required this.id,
    required this.title,
    required this.category,
    required this.description,
    required this.formats,
  });

  final String id;
  final String title;
  final String category;
  final String description;
  final List<String> formats;
}

/// Reports & Bulk ZIP Export hub (Patient, Hospital, Treatment, Disease, Expense, Donor).
class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  static const List<ReportExportPreset> _presets = <ReportExportPreset>[
    ReportExportPreset(
      id: 'rep-patient',
      title: 'Patient Case Pipeline Report',
      category: 'Clinical',
      description: 'Scoped intake, approval turnaround, active surgeries, and discharge status.',
      formats: <String>['PDF + QR', 'CSV', 'Bulk ZIP'],
    ),
    ReportExportPreset(
      id: 'rep-hospital',
      title: 'Hospital Occupancy & ICU Utilization',
      category: 'Operations',
      description:
          'Ward/bed census, ICU lock stats, and 7-day OT schedule load.',
      formats: <String>['PDF + QR', 'CSV'],
    ),
    ReportExportPreset(
      id: 'rep-expense',
      title: 'Charity Grants, Invoices & Payment Reconciliation',
      category: 'Finance',
      description: 'BDT totals across Cash, bKash, Nagad, and Card receipts with due aging.',
      formats: <String>['PDF + QR', 'CSV', 'Bulk ZIP'],
    ),
    ReportExportPreset(
      id: 'rep-donor',
      title: 'Donor Impact & Transparency Summary',
      category: 'Governance',
      description: 'De-identified PHI-safe beneficiary outcomes and grant allocation breakdown.',
      formats: <String>['PDF + QR', 'DOCX'],
    ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appCtx = ref.watch(appContextProvider);
    final theme = Theme.of(context);
    final semantic = context.helpsterColors;

    return PermissionGate(
      permission: 'report.export',
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Card(
            child: ListTile(
              leading: Icon(Icons.archive_rounded, color: semantic.aiAccent),
              title: Text(
                'Scoped Reports — ${appCtx.activeHospital.name}',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: const Text(
                'Exports strictly enforce tenant & hospital RLS and append an audit log entry.',
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          ..._presets.map((preset) {
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              preset.title,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Chip(label: Text(preset.category)),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        preset.description,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.sm,
                        children: preset.formats.map((fmt) {
                          return FilledButton.tonalIcon(
                            onPressed: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Queued "${preset.title}" ($fmt) for ${appCtx.activeHospital.code}.',
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(Icons.download_rounded, size: 16),
                            label: Text(fmt),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
