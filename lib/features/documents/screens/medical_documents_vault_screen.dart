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
  ref.watch(appContextProvider);
  return const <MedicalVaultDocument>[];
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
