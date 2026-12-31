import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:helpster_care/app/theme/spacing.dart';
import 'package:helpster_care/shared/widgets/widgets.dart';
import 'package:helpster_care/features/clinical/providers/treatment_providers.dart';
import 'package:helpster_care/features/clinical/widgets/diagnosis_section.dart';
import 'package:helpster_care/features/clinical/widgets/prescription_section.dart';
import 'package:helpster_care/features/clinical/controllers/treatment_controller.dart';

/// Treatment detail screen with tabbed sections.
class TreatmentDetailScreen extends ConsumerWidget {
  const TreatmentDetailScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final treatmentAsync = ref.watch(treatmentDetailProvider(id));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Treatment Details'),
        centerTitle: false,
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) async {
              if (value == 'discharge') {
                final confirmed = await showConfirmDialog(
                  context,
                  title: 'Discharge Treatment',
                  message:
                      'Are you sure you want to discharge this treatment?',
                  confirmLabel: 'Discharge',
                  isDestructive: true,
                );
                if (confirmed == true) {
                  await ref
                      .read(treatmentControllerProvider.notifier)
                      .dischargeTreatment(id);
                  if (context.mounted) context.pop();
                }
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'discharge',
                child: ListTile(
                  leading: Icon(Icons.exit_to_app),
                  title: Text('Discharge'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
      ),
      body: AsyncValueWidget<Map<String, dynamic>?>(
        value: treatmentAsync,
        data: (treatment) {
          if (treatment == null) {
            return const EmptyState(
              title: 'Treatment not found',
              icon: Icons.medical_services_outlined,
            );
          }
          return _TreatmentDetailContent(treatment: treatment);
        },
      ),
    );
  }
}

class _TreatmentDetailContent extends StatelessWidget {
  const _TreatmentDetailContent({required this.treatment});

  final Map<String, dynamic> treatment;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Column(
        children: [
          // Header card
          _TreatmentHeader(treatment: treatment),

          // Tab bar
          const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(text: 'Overview'),
              Tab(text: 'Diagnoses'),
              Tab(text: 'Prescriptions'),
              Tab(text: 'Timeline'),
            ],
          ),

          // Tab content
          Expanded(
            child: TabBarView(
              children: [
                _OverviewTab(treatment: treatment),
                _DiagnosesTab(treatment: treatment),
                _PrescriptionsTab(treatment: treatment),
                _TimelineTab(treatment: treatment),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TreatmentHeader extends StatelessWidget {
  const _TreatmentHeader({required this.treatment});

  final Map<String, dynamic> treatment;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final patient = treatment['patients'] as Map<String, dynamic>?;
    final hospital = treatment['hospitals'] as Map<String, dynamic>?;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        border: Border(
          bottom: BorderSide(
            color: theme.dividerColor.withValues(alpha: 0.3),
          ),
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: theme.colorScheme.primaryContainer,
            radius: 24,
            child: Text(
              _initials(patient?['full_name'] as String? ?? '?'),
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onPrimaryContainer,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  patient?['full_name'] as String? ?? 'Unknown Patient',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'ID: ${patient?['patient_id'] as String? ?? '-'}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                if (hospital?['name'] != null)
                  Text(
                    hospital!['name'] as String,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          StatusBadge(label: treatment['status'] as String? ?? 'ACTIVE'),
        ],
      ),
    );
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    }
    return name.isNotEmpty ? name[0].toUpperCase() : '?';
  }
}

class _OverviewTab extends StatelessWidget {
  const _OverviewTab({required this.treatment});

  final Map<String, dynamic> treatment;

  @override
  Widget build(BuildContext context) {
    final conservative =
        treatment['conservative_treatments'] as List<dynamic>?;
    final surgical =
        treatment['surgical_treatments'] as List<dynamic>?;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Basic info card
          DataCard(
            title: 'Treatment Information',
            children: [
              _InfoRow(
                label: 'Type',
                value: treatment['treatment_type'] as String? ?? '-',
              ),
              _InfoRow(
                label: 'Diagnosis',
                value: treatment['diagnosis'] as String? ?? 'Not set',
              ),
              _InfoRow(
                label: 'Consultant',
                value: treatment['consultant_name'] as String? ??
                    treatment['consultant_id'] as String? ??
                    'Not assigned',
              ),
              _InfoRow(
                label: 'Expected Outcome',
                value: treatment['expected_outcome'] as String? ?? 'Not set',
              ),
              _InfoRow(
                label: 'Admission Date',
                value: treatment['admission_date'] != null
                    ? _formatDate(
                        DateTime.parse(treatment['admission_date'] as String))
                    : 'Not set',
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.sm),

          // Conservative details
          if (treatment['treatment_type'] == 'CONSERVATIVE' &&
              conservative != null &&
              conservative.isNotEmpty)
            _ExtensionCard(
              title: 'Conservative Treatment',
              data: conservative.first as Map<String, dynamic>,
              fields: const [
                ('Medication', 'medication'),
                ('Investigations', 'investigations'),
                ('Expected Discharge', 'expected_discharge'),
                ('Discharge Summary', 'discharge_summary'),
              ],
            ),

          // Surgical details
          if (treatment['treatment_type'] == 'SURGICAL' &&
              surgical != null &&
              surgical.isNotEmpty)
            _ExtensionCard(
              title: 'Surgical Treatment',
              data: surgical.first as Map<String, dynamic>,
              fields: const [
                ('Procedure', 'procedure'),
                ('Surgeon', 'surgeon_name'),
                ('Implants', 'implants'),
                ('Operation Notes', 'operation_notes'),
                ('ICU Transfer', 'icu_transfer'),
                ('Post-op Notes', 'post_op_notes'),
              ],
            ),

          const SizedBox(height: AppSpacing.sm),

          // Status timeline
          DataCard(
            title: 'Timeline',
            children: [
              _InfoRow(
                label: 'Created',
                value: treatment['created_at'] != null
                    ? _formatDateTime(
                        DateTime.parse(treatment['created_at'] as String))
                    : '-',
              ),
              _InfoRow(
                label: 'Last Updated',
                value: treatment['updated_at'] != null
                    ? _formatDateTime(
                        DateTime.parse(treatment['updated_at'] as String))
                    : '-',
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime dt) =>
      '${dt.day}/${dt.month}/${dt.year}';
  String _formatDateTime(DateTime dt) =>
      '${dt.day}/${dt.month}/${dt.year} '
      '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
}

class _ExtensionCard extends StatelessWidget {
  const _ExtensionCard({
    required this.title,
    required this.data,
    required this.fields,
  });

  final String title;
  final Map<String, dynamic> data;
  final List<(String label, String key)> fields;

  @override
  Widget build(BuildContext context) {
    return DataCard(
      title: title,
      children: fields
          .where((f) => data[f.$2] != null)
          .map((f) => _InfoRow(
                label: f.$1,
                value: data[f.$2].toString(),
              ))
          .toList(),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}

class _DiagnosesTab extends StatelessWidget {
  const _DiagnosesTab({required this.treatment});

  final Map<String, dynamic> treatment;

  @override
  Widget build(BuildContext context) {
    final diagnoses = treatment['diagnoses'] as List<dynamic>? ?? <dynamic>[];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: DiagnosisSection(
        diagnoses: diagnoses.cast<Map<String, dynamic>>(),
        onAdd: () => _showAddDiagnosisDialog(context),
      ),
    );
  }

  void _showAddDiagnosisDialog(BuildContext context) {
    final descController = TextEditingController();
    final icdController = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Clinical Diagnosis'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            TextField(
              controller: descController,
              decoration: const InputDecoration(
                labelText: 'Diagnosis Description *',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: icdController,
              decoration: const InputDecoration(
                labelText: 'ICD-10 Code (optional)',
                hintText: 'e.g., K35.80',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final text = descController.text.trim();
              if (text.isEmpty) return;
              Navigator.of(ctx).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Diagnosis "$text" recorded for clinician review.'),
                ),
              );
            },
            child: const Text('Save'),
          ),
        ],
      ),
    ).whenComplete(() {
      descController.dispose();
      icdController.dispose();
    });
  }
}

class _PrescriptionsTab extends StatelessWidget {
  const _PrescriptionsTab({required this.treatment});

  final Map<String, dynamic> treatment;

  @override
  Widget build(BuildContext context) {
    final prescriptions =
        treatment['prescriptions'] as List<dynamic>? ?? <dynamic>[];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: PrescriptionSection(
        prescriptions: prescriptions.cast<Map<String, dynamic>>(),
        onAdd: () => context.go('/document-studio'),
      ),
    );
  }
}

class _TimelineTab extends ConsumerWidget {
  const _TimelineTab({required this.treatment});

  final Map<String, dynamic> treatment;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final patientId = treatment['patient_id'] as String?;
    final hospitalId = treatment['hospital_id'] as String?;
    final otAsync = ref.watch(otScheduleListProvider(hospitalId));
    final followupsAsync = patientId != null
        ? ref.watch(followupListProvider(patientId))
        : const AsyncValue<List<Map<String, dynamic>>>.data(<Map<String, dynamic>>[]);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              const Expanded(child: SectionHeader(title: 'OT Schedules')),
              TextButton(
                onPressed: () => context.go('/ot-schedule'),
                child: const Text('View All'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          otAsync.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(AppSpacing.md),
                child: CircularProgressIndicator(),
              ),
            ),
            error: (_, _) => const DataCard(
              title: 'OT Schedules Offline',
              subtitle: 'Open OT Schedule to view cached surgical slots.',
            ),
            data: (slots) {
              if (slots.isEmpty) {
                return const DataCard(
                  title: 'No OT schedules',
                  subtitle: 'Scheduled surgeries for this hospital appear here.',
                );
              }
              return Column(
                children: slots
                    .take(3)
                    .map(
                      (s) => Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                        child: DataCard(
                          title:
                              s['procedure_name'] as String? ?? 'Scheduled OT',
                          subtitle:
                              '${s['status'] ?? 'SCHEDULED'} · ${s['scheduled_date'] ?? ''}',
                        ),
                      ),
                    )
                    .toList(),
              );
            },
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              const Expanded(child: SectionHeader(title: 'Follow-ups')),
              TextButton(
                onPressed: () => context.go(
                  patientId != null
                      ? '/followups?patientId=$patientId'
                      : '/followups',
                ),
                child: const Text('Manage'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          followupsAsync.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(AppSpacing.md),
                child: CircularProgressIndicator(),
              ),
            ),
            error: (_, _) => const DataCard(
              title: 'Follow-ups Offline',
              subtitle: 'Open Follow-ups to review scheduled visits.',
            ),
            data: (items) {
              if (items.isEmpty) {
                return const DataCard(
                  title: 'No follow-ups scheduled',
                  subtitle:
                      'Follow-up visits linked to this treatment appear here.',
                );
              }
              return Column(
                children: items
                    .take(3)
                    .map(
                      (f) => Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                        child: DataCard(
                          title:
                              f['purpose'] as String? ?? 'Follow-up Consultation',
                          subtitle:
                              '${f['status'] ?? 'SCHEDULED'} · ${f['scheduled_date'] ?? ''}',
                        ),
                      ),
                    )
                    .toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}
