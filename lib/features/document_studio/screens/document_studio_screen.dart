import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'package:helpster_care/app/theme/radius.dart';
import 'package:helpster_care/app/theme/spacing.dart';
import 'package:helpster_care/app/theme/theme_extensions.dart';
import 'package:helpster_care/core/services/tenant_context_provider.dart';
import 'package:helpster_care/features/document_studio/controllers/document_studio_controller.dart';
import 'package:helpster_care/features/document_studio/models/studio_models.dart';
import 'package:helpster_care/shared/widgets/permission_gate.dart';

/// Unified Document Studio Screen: Invoices, Reports, Certificates & Bangladesh
/// Generic AI Prescriptions with Real-Time Live Preview + Embedded QR Codes.
class DocumentStudioScreen extends ConsumerStatefulWidget {
  const DocumentStudioScreen({super.key});

  @override
  ConsumerState<DocumentStudioScreen> createState() =>
      _DocumentStudioScreenState();
}

class _DocumentStudioScreenState extends ConsumerState<DocumentStudioScreen> {
  final TextEditingController _clientCtrl = TextEditingController();
  final TextEditingController _addressCtrl = TextEditingController();
  final TextEditingController _itemDescCtrl = TextEditingController(
    text: 'Charity Ward & Medication Package',
  );
  final TextEditingController _itemPriceCtrl = TextEditingController(
    text: '4500',
  );

  @override
  void dispose() {
    _clientCtrl.dispose();
    _addressCtrl.dispose();
    _itemDescCtrl.dispose();
    _itemPriceCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final studio = ref.watch(documentStudioProvider);
    final appCtx = ref.watch(appContextProvider);
    final ctrl = ref.read(documentStudioProvider.notifier);
    final theme = Theme.of(context);
    final semantic = context.helpsterColors;

    final scopedInvoices = appCtx.isSuperAdmin
        ? studio.invoices
        : studio.invoices
              .where((i) => i.hospitalId == appCtx.activeHospitalId)
              .toList();
    final scopedRx = appCtx.isSuperAdmin
        ? studio.prescriptions
        : studio.prescriptions
              .where((r) => r.hospitalId == appCtx.activeHospitalId)
              .toList();

    return PermissionGate(
      permission: 'document_studio.view',
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          // Module selector + AI/Manual mode toggle
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SegmentedButton<StudioModuleType>(
                segments: const <ButtonSegment<StudioModuleType>>[
                  ButtonSegment(
                    value: StudioModuleType.invoice,
                    label: Text('Invoices'),
                    icon: Icon(Icons.receipt_long_rounded, size: 16),
                  ),
                  ButtonSegment(
                    value: StudioModuleType.report,
                    label: Text('Reports'),
                    icon: Icon(Icons.assessment_rounded, size: 16),
                  ),
                  ButtonSegment(
                    value: StudioModuleType.certificate,
                    label: Text('Certs'),
                    icon: Icon(Icons.workspace_premium_rounded, size: 16),
                  ),
                  ButtonSegment(
                    value: StudioModuleType.prescription,
                    label: Text('Rx'),
                    icon: Icon(Icons.medication_rounded, size: 16),
                  ),
                ],
                selected: <StudioModuleType>{studio.activeModule},
                onSelectionChanged: (sel) => ctrl.selectModule(sel.first),
              ),
              FilterChip(
                label: Text(studio.aiMode ? 'AI Mode Active' : 'Manual Mode'),
                selected: studio.aiMode,
                avatar: Icon(
                  studio.aiMode
                      ? Icons.auto_awesome_rounded
                      : Icons.edit_document,
                  size: 16,
                ),
                onSelected: ctrl.toggleAiMode,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),

          // Customizable JSON/CSS template picker
          Wrap(
            spacing: AppSpacing.sm,
            children: studio.templatesForActiveModule.map((tpl) {
              return ChoiceChip(
                label: Text('${tpl.name} Template'),
                selected: studio.selectedTemplateStyle == tpl.styleKey,
                onSelected: (_) => ctrl.selectTemplate(tpl.styleKey),
              );
            }).toList(),
          ),

          if (studio.statusBanner != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Card(
              color: semantic.success.withValues(alpha: 0.12),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: Row(
                  children: [
                    Icon(Icons.check_circle_rounded, color: semantic.success),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(child: Text(studio.statusBanner!)),
                  ],
                ),
              ),
            ),
          ],

          const SizedBox(height: AppSpacing.md),

          if (studio.activeModule == StudioModuleType.invoice) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Create Hospital Invoice (${studio.selectedTemplateStyle.toUpperCase()})',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextField(
                      controller: _clientCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Patient / Client Name',
                        hintText: 'Enter patient or client full name',
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextField(
                      controller: _addressCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Address',
                        hintText: 'Dhaka, Bangladesh',
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: _itemDescCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Line Item',
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: TextField(
                            controller: _itemPriceCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Amount (BDT)',
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        FilledButton.icon(
                          onPressed: () {
                            final name = _clientCtrl.text.trim().isEmpty
                                ? 'Charity Beneficiary'
                                : _clientCtrl.text.trim();
                            final price =
                                double.tryParse(_itemPriceCtrl.text.trim()) ??
                                4500;
                            ctrl.createInvoice(
                              clientName: name,
                              clientAddress: _addressCtrl.text.trim().isEmpty
                                  ? appCtx.activeHospital.division
                                  : _addressCtrl.text.trim(),
                              items: <InvoiceLineItem>[
                                InvoiceLineItem(
                                  description: _itemDescCtrl.text.trim(),
                                  quantity: 1,
                                  unitPrice: price,
                                ),
                              ],
                            );
                          },
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('Generate Invoice'),
                        ),
                        FilledButton.tonalIcon(
                          onPressed: ctrl.exportLatestInvoicePdfBytes,
                          icon: const Icon(Icons.picture_as_pdf_rounded),
                          label: const Text('Offline QR PDF'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            // Live Preview Card with Embedded QR Code
            if (scopedInvoices.isNotEmpty)
              _LiveInvoicePreviewCard(
                invoice: scopedInvoices.first,
                hospitalName: appCtx.activeHospital.name,
                onSendEmail: () => ctrl.dispatchTransactionalEmail(
                  recipientEmail: 'accounts@helpstercare.org',
                  subject: 'Invoice ${scopedInvoices.first.invoiceNumber}',
                  referenceId: scopedInvoices.first.id,
                ),
              ),
          ],

          if (studio.activeModule == StudioModuleType.prescription) ...[
            Card(
              color: semantic.warning.withValues(alpha: 0.12),
              child: ListTile(
                leading: Icon(
                  Icons.verified_user_rounded,
                  color: semantic.warning,
                ),
                title: const Text(
                  'Bangladesh STG Generic-Drug AI Prescription',
                ),
                subtitle: const Text(
                  'Temperature 0.25 • Generic nomenclature only • Licensed doctor verification mandatory before PDF export.',
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            ...scopedRx.map((rx) {
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${rx.rxNumber} • ${rx.patientName} (${rx.patientAge}y)',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Chip(
                            label: Text(
                              rx.clinicianVerified
                                  ? 'Verified Rx'
                                  : 'Awaiting Doctor Sign-Off',
                            ),
                            backgroundColor:
                                (rx.clinicianVerified
                                        ? semantic.success
                                        : semantic.warning)
                                    .withValues(alpha: 0.16),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Probable Diagnosis: ${rx.probableDiagnosis}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      ...rx.treatmentPlan.map(
                        (m) => Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            '• ${m.genericName} ${m.dose} (${m.route}) — ${m.frequency} × ${m.duration}',
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Red Flags: ${rx.redFlags.join(' • ')}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: semantic.danger,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      if (!rx.clinicianVerified)
                        FilledButton.icon(
                          onPressed: () {
                            final verifier = appCtx.profileFullName.isNotEmpty
                                ? appCtx.profileFullName
                                : 'Verified Clinician';
                            ctrl.verifyPrescription(
                              rxId: rx.id,
                              doctorName: verifier,
                            );
                          },
                          icon: const Icon(Icons.verified_rounded),
                          label: const Text('Clinician Verify & Sign Rx'),
                        ),
                    ],
                  ),
                ),
              );
            }),
          ],

          if (studio.activeModule == StudioModuleType.report)
            ...studio.reports.map(
              (r) => Card(
                child: ListTile(
                  leading: Icon(Icons.assessment_rounded, color: semantic.info),
                  title: Text('${r.reportNumber} — ${r.title}'),
                  subtitle: Text('${r.periodRange}\n${r.summary}'),
                  isThreeLine: true,
                ),
              ),
            ),

          if (studio.activeModule == StudioModuleType.certificate)
            ...studio.certificates.map(
              (c) => Card(
                child: ListTile(
                  leading: Icon(
                    Icons.workspace_premium_rounded,
                    color: semantic.aiGlow,
                  ),
                  title: Text('${c.certificateNumber} — ${c.title}'),
                  subtitle: Text(
                    'Recipient: ${c.recipientName}\nIssued by ${c.issuerName} (${c.issuedDate})',
                  ),
                  isThreeLine: true,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _LiveInvoicePreviewCard extends StatelessWidget {
  const _LiveInvoicePreviewCard({
    required this.invoice,
    required this.hospitalName,
    required this.onSendEmail,
  });

  final StudioInvoice invoice;
  final String hospitalName;
  final VoidCallback onSendEmail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.helpsterColors;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Live Preview — ${invoice.invoiceNumber}',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '$hospitalName • ${invoice.clientName}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    border: Border.all(color: semantic.borderSubtle),
                  ),
                  child: QrImageView(
                    data:
                        'https://verify.helpstercare.org/doc/${invoice.invoiceNumber}?h=${invoice.qrHash}',
                    size: 56,
                  ),
                ),
              ],
            ),
            const Divider(height: AppSpacing.md),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Total: BDT ${invoice.totalAmount.toStringAsFixed(0)}',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Chip(
                  label: Text(
                    '${invoice.paymentStatus} • Due BDT ${invoice.dueAmount.toStringAsFixed(0)}',
                  ),
                  backgroundColor:
                      (invoice.paymentStatus == 'PAID'
                              ? semantic.success
                              : semantic.warning)
                          .withValues(alpha: 0.16),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton.icon(
              onPressed: onSendEmail,
              icon: const Icon(Icons.email_outlined, size: 16),
              label: const Text('Send Verified Invoice Email'),
            ),
          ],
        ),
      ),
    );
  }
}
