import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:helpster_care/app/router/app_router.dart';
import 'package:helpster_care/app/theme/spacing.dart';
import 'package:helpster_care/app/theme/theme_extensions.dart';
import 'package:helpster_care/core/services/app_error_formatter.dart';
import 'package:helpster_care/core/services/tenant_context_provider.dart';
import 'package:helpster_care/features/clinical/models/treatment_filter.dart';
import 'package:helpster_care/features/clinical/providers/treatment_providers.dart';
import 'package:helpster_care/features/clinical/routes/treatment_routes.dart';
import 'package:helpster_care/features/clinical/widgets/treatment_card.dart';
import 'package:helpster_care/features/patients/controllers/patient_detail_controller.dart';
import 'package:helpster_care/features/patients/controllers/patient_list_controller.dart';
import 'package:helpster_care/features/patients/routes/patient_routes.dart';
import 'package:helpster_care/features/patients/widgets/patient_info_section.dart';
import 'package:helpster_care/features/patients/widgets/patient_notes_section.dart';
import 'package:helpster_care/features/patients/widgets/patient_status_timeline.dart';
import 'package:helpster_care/shared/models/patient.dart';
import 'package:helpster_care/shared/widgets/async_value_widget.dart';
import 'package:helpster_care/shared/widgets/confirm_dialog.dart';
import 'package:helpster_care/shared/widgets/data_card.dart';
import 'package:helpster_care/shared/widgets/empty_state.dart';
import 'package:helpster_care/shared/widgets/status_badge.dart';

/// Full detail view for a single patient with complete, live-wired tabbed
/// sections (Info, Contacts, Treatments, Documents, Timeline, Notes).
class PatientDetailScreen extends ConsumerWidget {
  const PatientDetailScreen({
    super.key,
    required this.patientId,
  });

  final String patientId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final semantic = context.helpsterColors;
    final appCtx = ref.watch(appContextProvider);
    final detailAsync = ref.watch(patientDetailControllerProvider(patientId));

    return Scaffold(
      backgroundColor: semantic.canvas,
      appBar: AppBar(
        backgroundColor: semantic.heroStart,
        foregroundColor: Colors.white,
        title: const Text('Patient Details'),
        actions: <Widget>[
          if (appCtx.hasPermission('patient.update'))
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              tooltip: 'Edit patient',
              onPressed: () => context.push(PatientRoutes.editPath(patientId)),
            ),
          if (appCtx.hasPermission('patient.delete'))
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Delete patient',
              onPressed: () => _confirmDelete(context, ref),
            ),
        ],
      ),
      body: AsyncValueWidget<PatientDetailData>(
        value: detailAsync,
        loading: const Center(child: CircularProgressIndicator()),
        error: (err, _) => _ErrorView(
          message: AppErrorFormatter.toUserMessage(
            err,
            fallback: 'Unable to load this patient record.',
          ),
          onRetry: () => ref
              .read(patientDetailControllerProvider(patientId).notifier)
              .refresh(),
        ),
        data: (detail) => _PatientDetailBody(
          detail: detail,
          patientId: patientId,
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDeleteConfirmDialog(
      context,
      itemName: 'this patient record',
    );
    if (confirmed != true) return;

    try {
      await ref.read(patientRepositoryProvider).deletePatient(patientId);
      ref.invalidate(patientListControllerProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Patient record archived.')),
        );
        context.pop();
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppErrorFormatter.toUserMessage(
                e,
                fallback: 'Failed to delete patient record.',
              ),
            ),
          ),
        );
      }
    }
  }
}

class _PatientDetailBody extends ConsumerStatefulWidget {
  const _PatientDetailBody({
    required this.detail,
    required this.patientId,
  });

  final PatientDetailData detail;
  final String patientId;

  @override
  ConsumerState<_PatientDetailBody> createState() => _PatientDetailBodyState();
}

class _PatientDetailBodyState extends ConsumerState<_PatientDetailBody>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  static const _tabs = <String>[
    'Info',
    'Contacts',
    'Treatments',
    'Documents',
    'Timeline',
    'Notes',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final patient = widget.detail.patient;

    return Column(
      children: <Widget>[
        _PatientHeader(patient: patient),
        TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          tabs: _tabs.map((label) => Tab(text: label)).toList(),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: <Widget>[
              // 1. Info tab
              PatientInfoSection(
                patient: patient,
                contacts: widget.detail.contacts,
                addresses: widget.detail.addresses,
                guardians: widget.detail.guardians,
              ),

              // 2. Contacts, Addresses & Guardians tab (dedicated view)
              _PatientContactsTab(
                contacts: widget.detail.contacts,
                addresses: widget.detail.addresses,
                guardians: widget.detail.guardians,
              ),

              // 3. Treatments tab (live provider-backed list + create CTA)
              _PatientTreatmentsTab(patientId: widget.patientId),

              // 4. Documents tab (linked vault + Document Studio actions)
              _PatientDocumentsTab(patient: patient),

              // 5. Status Timeline tab
              PatientStatusTimeline(
                statusHistory: widget.detail.statusHistory,
              ),

              // 6. Clinical Notes tab
              PatientNotesSection(
                notes: widget.detail.notes,
                patientId: widget.patientId,
                onAddNote: (noteText, noteType) =>
                    _addNote(context, noteText, noteType),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<bool> _addNote(
    BuildContext context,
    String noteText,
    String noteType,
  ) async {
    try {
      final repo = ref.read(patientRepositoryProvider);
      final note = PatientNote(
        id: 'note_${DateTime.now().microsecondsSinceEpoch}',
        patientId: widget.patientId,
        note: noteText,
        noteType: noteType,
        createdAt: DateTime.now(),
      );
      await repo.addNote(note);
      await ref
          .read(patientDetailControllerProvider(widget.patientId).notifier)
          .refresh();
      return true;
    } catch (_) {
      return false;
    }
  }
}

class _PatientContactsTab extends StatelessWidget {
  const _PatientContactsTab({
    required this.contacts,
    required this.addresses,
    required this.guardians,
  });

  final List<PatientContact> contacts;
  final List<PatientAddress> addresses;
  final List<PatientGuardian> guardians;

  @override
  Widget build(BuildContext context) {
    if (contacts.isEmpty && addresses.isEmpty && guardians.isEmpty) {
      return const EmptyState(
        title: 'No Contacts Recorded',
        subtitle: 'Edit the patient record to add phone numbers, addresses, or guardians.',
        icon: Icons.contact_phone_outlined,
      );
    }

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: <Widget>[
        if (contacts.isNotEmpty) ...<Widget>[
          DataCard(
            title: 'Phone & Emergency Contacts',
            children: contacts
                .map(
                  (c) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.phone_outlined),
                    title: Text(c.phone ?? c.email ?? 'Contact'),
                    subtitle: Text(
                      <String>[
                        if (c.isEmergency) 'Emergency Contact' else 'Primary',
                        ?c.email,
                      ].join(' · '),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        if (addresses.isNotEmpty) ...<Widget>[
          DataCard(
            title: 'Addresses',
            children: addresses
                .map(
                  (a) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.location_on_outlined),
                    title: Text(
                      <String>[
                        ?a.street,
                        ?a.upazila,
                        ?a.district,
                        ?a.division,
                      ].where((s) => s.isNotEmpty).join(', '),
                    ),
                    subtitle: Text(a.addressType),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        if (guardians.isNotEmpty)
          DataCard(
            title: 'Guardians / Next of Kin',
            children: guardians
                .map(
                  (g) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.family_restroom_outlined),
                    title: Text(g.fullName),
                    subtitle: Text(
                      <String>[
                        g.relationship ?? 'Guardian',
                        ?g.phone,
                      ].join(' · '),
                    ),
                  ),
                )
                .toList(),
          ),
      ],
    );
  }
}

class _PatientTreatmentsTab extends ConsumerWidget {
  const _PatientTreatmentsTab({required this.patientId});

  final String patientId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = TreatmentFilter(patientId: patientId);
    final treatmentsAsync = ref.watch(treatmentListProvider(filter));

    return AsyncValueWidget<List<Map<String, dynamic>>>(
      value: treatmentsAsync,
      data: (treatments) {
        if (treatments.isEmpty) {
          return EmptyState(
            title: 'No Treatments Yet',
            subtitle:
                'Start a conservative or surgical treatment plan for this patient.',
            icon: Icons.medical_services_outlined,
            actionLabel: 'Add Treatment',
            onAction: () => context.push(
              '${ClinicalRoutes.treatmentCreate}?patientId=$patientId',
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(AppSpacing.md),
          itemCount: treatments.length + 1,
          itemBuilder: (context, index) {
            if (index == 0) {
              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text(
                      '${treatments.length} Treatment Plan${treatments.length == 1 ? '' : 's'}',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () => context.push(
                        '${ClinicalRoutes.treatmentCreate}?patientId=$patientId',
                      ),
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('New Plan'),
                    ),
                  ],
                ),
              );
            }
            final t = treatments[index - 1];
            final hospital = t['hospitals'] as Map<String, dynamic>?;
            return TreatmentCard(
              patientName:
                  (t['patients'] as Map<String, dynamic>?)?['full_name']
                      as String? ??
                  'Patient',
              patientId:
                  (t['patients'] as Map<String, dynamic>?)?['patient_id']
                      as String? ??
                  patientId,
              treatmentType: t['treatment_type'] as String? ?? 'CONSERVATIVE',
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
        );
      },
    );
  }
}

class _PatientDocumentsTab extends StatelessWidget {
  const _PatientDocumentsTab({required this.patient});

  final Patient patient;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: <Widget>[
        DataCard(
          title: 'Private Medical Document Vault',
          subtitle:
              'Prescriptions, lab reports, imaging, consent forms, and charity grant PDFs for ${patient.fullName} (${patient.patientId}).',
          children: <Widget>[
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: <Widget>[
                FilledButton.icon(
                  onPressed: () => context.go(AppRoutes.documents),
                  icon: const Icon(Icons.folder_special_outlined, size: 18),
                  label: const Text('Open Medical Vault'),
                ),
                FilledButton.tonalIcon(
                  onPressed: () => context.go(AppRoutes.documentStudio),
                  icon: const Icon(Icons.qr_code_2_rounded, size: 18),
                  label: const Text('Generate QR PDF / Rx'),
                ),
                OutlinedButton.icon(
                  onPressed: () => context.go(
                    '${AppRoutes.followups}?patientId=${patient.id}',
                  ),
                  icon: const Icon(Icons.event_repeat_outlined, size: 18),
                  label: const Text('View Follow-ups'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'All uploaded documents use private tenant-scoped buckets with temporary signed URLs and are excluded from Android cloud backups.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _PatientHeader extends StatelessWidget {
  const _PatientHeader({required this.patient});

  final Patient patient;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
      ),
      child: Row(
        children: <Widget>[
          CircleAvatar(
            radius: 30,
            backgroundColor: theme.colorScheme.primaryContainer,
            child: patient.photoPath != null && patient.photoPath!.isNotEmpty
                ? ClipOval(
                    child: Image.network(
                      patient.photoPath!,
                      width: 60,
                      height: 60,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) =>
                          const Icon(Icons.person, size: 32),
                    ),
                  )
                : const Icon(Icons.person, size: 32),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  patient.fullName,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  patient.patientId,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontFamily: 'monospace',
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                StatusBadge(label: _humanize(patient.status)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _humanize(String status) {
    return status
        .split('_')
        .map(
          (word) => word.isNotEmpty
              ? '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}'
              : '',
        )
        .join(' ');
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({
    required this.message,
    this.onRetry,
  });

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.error_outline, size: 64, color: theme.colorScheme.error),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Failed to load patient',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              message,
              style: theme.textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
            if (onRetry != null) ...<Widget>[
              const SizedBox(height: AppSpacing.lg),
              FilledButton.tonalIcon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
