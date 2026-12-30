import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:helpster_care/app/theme/spacing.dart';
import 'package:helpster_care/app/theme/theme_extensions.dart';
import 'package:helpster_care/core/services/tenant_context_provider.dart';
import 'package:helpster_care/shared/widgets/empty_state.dart';
import 'package:helpster_care/shared/widgets/permission_gate.dart';

@immutable
class MedicalVaultDocument {
  const MedicalVaultDocument({
    required this.id,
    required this.hospitalId,
    required this.patientCode,
    required this.category,
    required this.title,
    required this.mimeType,
    required this.sizeLabel,
    required this.storagePath,
    this.ocrVerified = false,
  });

  final String id;
  final String hospitalId;
  final String patientCode;
  final String category;
  final String title;
  final String mimeType;
  final String sizeLabel;
  final String storagePath;
  final bool ocrVerified;
}

final medicalVaultProvider = Provider<List<MedicalVaultDocument>>((ref) {
  final ctx = ref.watch(appContextProvider);
  const docs = <MedicalVaultDocument>[
    MedicalVaultDocument(
      id: 'doc-v1',
      hospitalId: 'hosp-dhaka-01',
      patientCode: 'PAT-2026-000101',
      category: 'RADIOLOGY',
      title: 'Abdominal Ultrasound & Pre-Op Imaging',
      mimeType: 'application/pdf',
      sizeLabel: '1.8 MB',
      storagePath: 'Storage/helpster-care-bd/patients/PAT-2026-000101/radiology/a4f1c9.pdf',
      ocrVerified: true,
    ),
    MedicalVaultDocument(
      id: 'doc-v2',
      hospitalId: 'hosp-dhaka-01',
      patientCode: 'PAT-2026-000101',
      category: 'CONSENT',
      title: 'Signed Surgical Informed Consent',
      mimeType: 'image/webp',
      sizeLabel: '420 KB',
      storagePath: 'Storage/helpster-care-bd/patients/PAT-2026-000101/consent/9be201.webp',
      ocrVerified: true,
    ),
    MedicalVaultDocument(
      id: 'doc-v3',
      hospitalId: 'hosp-ctg-02',
      patientCode: 'PAT-2026-000108',
      category: 'LAB_REPORT',
      title: 'CBC, Serum Creatinine & HbA1c Panel',
      mimeType: 'application/pdf',
      sizeLabel: '640 KB',
      storagePath:
          'Storage/helpster-care-bd/patients/PAT-2026-000108/lab/7c20aa.pdf',
      ocrVerified: false,
    ),
  ];

  return ctx.isSuperAdmin
      ? docs
      : docs.where((d) => d.hospitalId == ctx.activeHospitalId).toList();
});

/// Private Medical Document Vault screen (signed URL downloads only; metadata synced via PowerSync).
class MedicalDocumentsVaultScreen extends ConsumerWidget {
  const MedicalDocumentsVaultScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final docs = ref.watch(medicalVaultProvider);
    final theme = Theme.of(context);
    final semantic = context.helpsterColors;

    return PermissionGate(
      permission: 'patient.read',
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.sm,
            ),
            child: Card(
              child: ListTile(
                leading: Icon(Icons.lock_rounded, color: semantic.success),
                title: const Text('Private Medical Bucket (Signed URLs Only)'),
                subtitle: const Text(
                  'Only metadata syncs offline via PowerSync. Binary scans download on demand with SHA-256 verification.',
                ),
              ),
            ),
          ),
          Expanded(
            child: docs.isEmpty
                ? const EmptyState(
                    title: 'No Medical Documents',
                    subtitle: 'Upload prescriptions, labs, imaging, or signed consents.',
                    icon: Icons.folder_special_outlined,
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    itemCount: docs.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (context, idx) {
                      final doc = docs[idx];
                      return Card(
                        child: ListTile(
                          leading: Icon(
                            doc.mimeType == 'application/pdf'
                                ? Icons.picture_as_pdf_rounded
                                : Icons.image_rounded,
                            color: theme.colorScheme.primary,
                          ),
                          title: Text(
                            doc.title,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          subtitle: Text(
                            '${doc.patientCode} • ${doc.category} • ${doc.sizeLabel}',
                          ),
                          trailing: Chip(
                            label: Text(
                              doc.ocrVerified ? 'OCR Verified' : 'Verify OCR',
                              style: theme.textTheme.labelSmall,
                            ),
                            backgroundColor:
                                (doc.ocrVerified
                                        ? semantic.success
                                        : semantic.warning)
                                    .withValues(alpha: 0.16),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
