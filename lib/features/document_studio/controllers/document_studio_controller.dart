/// Riverpod 3 controller for Helpster Care v2.0.0 Document Studio.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:helpster_care/core/services/edge_function_service.dart';
import 'package:helpster_care/core/services/tenant_context_provider.dart';
import 'package:helpster_care/features/document_studio/models/studio_models.dart';
import 'package:helpster_care/features/document_studio/services/offline_pdf_export_service.dart';

@immutable
class DocumentStudioState {
  const DocumentStudioState({
    required this.activeModule,
    required this.aiMode,
    required this.selectedTemplateStyle,
    required this.templates,
    required this.invoices,
    required this.reports,
    required this.certificates,
    required this.prescriptions,
    this.statusBanner,
  });

  final StudioModuleType activeModule;
  final bool aiMode;
  final String selectedTemplateStyle;
  final List<StudioTemplate> templates;
  final List<StudioInvoice> invoices;
  final List<StudioReport> reports;
  final List<StudioCertificate> certificates;
  final List<BangladeshPrescription> prescriptions;
  final String? statusBanner;

  List<StudioTemplate> get templatesForActiveModule =>
      templates.where((t) => t.moduleType == activeModule).toList();

  DocumentStudioState copyWith({
    StudioModuleType? activeModule,
    bool? aiMode,
    String? selectedTemplateStyle,
    List<StudioTemplate>? templates,
    List<StudioInvoice>? invoices,
    List<StudioReport>? reports,
    List<StudioCertificate>? certificates,
    List<BangladeshPrescription>? prescriptions,
    String? statusBanner,
  }) {
    return DocumentStudioState(
      activeModule: activeModule ?? this.activeModule,
      aiMode: aiMode ?? this.aiMode,
      selectedTemplateStyle:
          selectedTemplateStyle ?? this.selectedTemplateStyle,
      templates: templates ?? this.templates,
      invoices: invoices ?? this.invoices,
      reports: reports ?? this.reports,
      certificates: certificates ?? this.certificates,
      prescriptions: prescriptions ?? this.prescriptions,
      statusBanner: statusBanner,
    );
  }
}

class DocumentStudioController extends Notifier<DocumentStudioState> {
  static const List<StudioTemplate> _seedTemplates = <StudioTemplate>[
    StudioTemplate(
      id: 'tpl-inv-1',
      moduleType: StudioModuleType.invoice,
      name: 'Classic',
      styleKey: 'classic',
      primaryHex: '#0E7C7B',
      accentHex: '#F59E0B',
      showQr: true,
      isDefault: true,
    ),
    StudioTemplate(
      id: 'tpl-inv-2',
      moduleType: StudioModuleType.invoice,
      name: 'Modern',
      styleKey: 'modern',
      primaryHex: '#065F5B',
      accentHex: '#10B981',
      showQr: true,
    ),
    StudioTemplate(
      id: 'tpl-inv-3',
      moduleType: StudioModuleType.invoice,
      name: 'Minimalist',
      styleKey: 'minimalist',
      primaryHex: '#0F172A',
      accentHex: '#0E7C7B',
      showQr: true,
    ),
    StudioTemplate(
      id: 'tpl-rpt-1',
      moduleType: StudioModuleType.report,
      name: 'Formal',
      styleKey: 'formal',
      primaryHex: '#0E7C7B',
      accentHex: '#0284C7',
      showQr: true,
      isDefault: true,
    ),
    StudioTemplate(
      id: 'tpl-rpt-2',
      moduleType: StudioModuleType.report,
      name: 'Scientific',
      styleKey: 'scientific',
      primaryHex: '#1E293B',
      accentHex: '#0E7C7B',
      showQr: true,
    ),
    StudioTemplate(
      id: 'tpl-rpt-3',
      moduleType: StudioModuleType.report,
      name: 'Stylish',
      styleKey: 'stylish',
      primaryHex: '#064E3B',
      accentHex: '#F59E0B',
      showQr: true,
    ),
    StudioTemplate(
      id: 'tpl-crt-1',
      moduleType: StudioModuleType.certificate,
      name: 'Elegant',
      styleKey: 'elegant',
      primaryHex: '#0E7C7B',
      accentHex: '#D97706',
      showQr: true,
      isDefault: true,
    ),
    StudioTemplate(
      id: 'tpl-crt-2',
      moduleType: StudioModuleType.certificate,
      name: 'Bold',
      styleKey: 'bold',
      primaryHex: '#065F5B',
      accentHex: '#F59E0B',
      showQr: true,
    ),
    StudioTemplate(
      id: 'tpl-crt-3',
      moduleType: StudioModuleType.certificate,
      name: 'Modern',
      styleKey: 'modern',
      primaryHex: '#0F766E',
      accentHex: '#14B8A6',
      showQr: true,
    ),
    StudioTemplate(
      id: 'tpl-rx-1',
      moduleType: StudioModuleType.prescription,
      name: 'Doctor Classic',
      styleKey: 'doctor_classic',
      primaryHex: '#0E7C7B',
      accentHex: '#0F172A',
      showQr: true,
      isDefault: true,
    ),
    StudioTemplate(
      id: 'tpl-rx-2',
      moduleType: StudioModuleType.prescription,
      name: 'Modern Medical',
      styleKey: 'modern_medical',
      primaryHex: '#0369A1',
      accentHex: '#0E7C7B',
      showQr: true,
    ),
    StudioTemplate(
      id: 'tpl-rx-3',
      moduleType: StudioModuleType.prescription,
      name: 'Pediatric',
      styleKey: 'pediatric',
      primaryHex: '#0D9488',
      accentHex: '#F59E0B',
      showQr: true,
    ),
  ];

  @override
  DocumentStudioState build() {
    final seedInvoices = <StudioInvoice>[
      StudioInvoice(
        id: 'inv-1001',
        hospitalId: 'hosp-dhaka-01',
        invoiceNumber: 'INV-2026-0001',
        clientName: 'Rahim Uddin (PAT-2026-000101)',
        clientAddress: 'Mirpur-10, Dhaka',
        items: const <InvoiceLineItem>[
          InvoiceLineItem(
            description: 'Laparoscopic Surgical Package',
            quantity: 1,
            unitPrice: 18500,
          ),
          InvoiceLineItem(
            description: 'Pre-Op Lab & Ultrasound Panel',
            quantity: 1,
            unitPrice: 3200,
          ),
        ],
        taxRate: 0,
        discountAmount: 15000,
        paidAmount: 4500,
        dueDate: '2026-12-31',
        templateStyle: 'classic',
        qrHash: buildDocumentQrHash('INV-2026-0001', 'Rahim Uddin'),
      ),
      StudioInvoice(
        id: 'inv-1002',
        hospitalId: 'hosp-ctg-02',
        invoiceNumber: 'INV-2026-0002',
        clientName: 'Sumaiya Akter (PAT-2026-000108)',
        clientAddress: 'Agrabad, Chattogram',
        items: const <InvoiceLineItem>[
          InvoiceLineItem(
            description: 'Orthopedic Casting & X-Ray',
            quantity: 1,
            unitPrice: 4800,
          ),
        ],
        taxRate: 0,
        discountAmount: 2000,
        paidAmount: 0,
        dueDate: '2027-01-04',
        templateStyle: 'modern',
        qrHash: buildDocumentQrHash('INV-2026-0002', 'Sumaiya Akter'),
      ),
    ];

    final seedReports = <StudioReport>[
      StudioReport(
        id: 'rpt-2001',
        hospitalId: 'hosp-dhaka-01',
        reportNumber: 'RPT-2026-0014',
        reportType: 'CLINICAL',
        title: 'December Charity Surgery Outcomes Brief',
        periodRange: '2026-12-01 to 2026-12-30',
        summary: '42 charity surgical interventions completed with 98.1% complication-free discharge rate.',
        metrics: const <String, String>{
          'Total Surgeries': '42',
          'Bed Occupancy': '75%',
          'Avg Grant Coverage': '88%',
        },
        templateStyle: 'formal',
        qrHash: buildDocumentQrHash('RPT-2026-0014', 'December Outcomes'),
      ),
    ];

    final seedCerts = <StudioCertificate>[
      StudioCertificate(
        id: 'crt-3001',
        hospitalId: 'hosp-dhaka-01',
        certificateNumber: 'CRT-2026-0041',
        recipientName: 'Rahim Uddin',
        title: 'Charity Medical Grant & Fitness Certificate',
        bodyText: 'Certified eligible for full humanitarian surgical sponsorship at Dhaka Medical Charity Wing.',
        issuerName: 'Dr. Tapash Paul, FCPS (Surgery)',
        issuedDate: '2026-12-30',
        templateStyle: 'elegant',
        qrHash: buildDocumentQrHash('CRT-2026-0041', 'Rahim Uddin'),
      ),
    ];

    final seedRx = <BangladeshPrescription>[
      BangladeshPrescription(
        id: 'rx-4001',
        hospitalId: 'hosp-dhaka-01',
        rxNumber: 'RX-2026-0088',
        patientName: 'Rahim Uddin',
        patientAge: 46,
        probableDiagnosis: 'Acute Calculous Cholecystitis (Post-Op Day 1)',
        differentialDiagnosis: const <String>[
          'Biliary Colic',
          'Acute Cholangitis',
          'Peptic Ulcer Perforation',
        ],
        investigationPlan: const <String>[
          'CBC with Neutrophil count',
          'Serum Bilirubin & ALT',
          'Post-Op Wound Inspection',
        ],
        treatmentPlan: const <PrescriptionMedication>[
          PrescriptionMedication(
            genericName: 'Paracetamol',
            dose: '500 mg',
            frequency: 'Every 8 hours',
            duration: '5 days',
            route: 'Oral',
            instructions: 'After meal',
          ),
          PrescriptionMedication(
            genericName: 'Omeprazole',
            dose: '20 mg',
            frequency: 'Twice daily',
            duration: '14 days',
            route: 'Oral',
            instructions: '30 min before meals',
          ),
        ],
        redFlags: const <String>[
          'Fever > 38.5°C or rigors',
          'Severe right upper quadrant pain or jaundice',
          'Purulent discharge from port site',
        ],
        followUpAdvice: 'Return in 7 days for suture inspection or immediately if red flags occur.',
        templateStyle: 'doctor_classic',
        qrHash: buildDocumentQrHash('RX-2026-0088', 'Rahim Uddin'),
        aiAssisted: true,
        clinicianVerified: false,
      ),
    ];

    return DocumentStudioState(
      activeModule: StudioModuleType.invoice,
      aiMode: true,
      selectedTemplateStyle: 'classic',
      templates: _seedTemplates,
      invoices: seedInvoices,
      reports: seedReports,
      certificates: seedCerts,
      prescriptions: seedRx,
    );
  }

  void selectModule(StudioModuleType module) {
    final matching = state.templates
        .where((t) => t.moduleType == module)
        .toList();
    state = state.copyWith(
      activeModule: module,
      selectedTemplateStyle: matching.isNotEmpty
          ? matching.first.styleKey
          : 'classic',
    );
  }

  void toggleAiMode(bool aiMode) {
    state = state.copyWith(aiMode: aiMode);
  }

  void selectTemplate(String styleKey) {
    state = state.copyWith(selectedTemplateStyle: styleKey);
  }

  StudioInvoice createInvoice({
    required String clientName,
    required String clientAddress,
    required List<InvoiceLineItem> items,
    double taxRate = 0,
    double discountAmount = 0,
    String dueDate = '2027-01-15',
  }) {
    final appCtx = ref.read(appContextProvider);
    final seq = (state.invoices.length + 1).toString().padLeft(4, '0');
    final number = 'INV-${DateTime.now().year}-$seq';
    final inv = StudioInvoice(
      id: 'inv-${DateTime.now().millisecondsSinceEpoch}',
      hospitalId: appCtx.activeHospitalId,
      invoiceNumber: number,
      clientName: clientName.trim(),
      clientAddress: clientAddress.trim(),
      items: items,
      taxRate: taxRate,
      discountAmount: discountAmount,
      paidAmount: 0,
      dueDate: dueDate,
      templateStyle: state.selectedTemplateStyle,
      qrHash: buildDocumentQrHash(number, clientName),
      aiGenerated: state.aiMode,
    );
    state = state.copyWith(
      invoices: <StudioInvoice>[inv, ...state.invoices],
      statusBanner:
          'Created $number with QR hash ${inv.qrHash.substring(0, 10)}.',
    );
    if (appCtx.isOffline) {
      ref.read(appContextProvider.notifier).incrementPendingSync();
    }
    return inv;
  }

  /// Applies a verified payment to an invoice (called by PaymentsController).
  void applyPaymentToInvoice(String invoiceId, double amount) {
    final updated = state.invoices.map((inv) {
      if (inv.id != invoiceId) return inv;
      return inv.copyWith(paidAmount: inv.paidAmount + amount);
    }).toList();
    state = state.copyWith(invoices: updated);
  }

  /// Mandatory clinician verification gate for AI Prescriptions (AGENTS.md §2 & §6E).
  bool verifyPrescription({required String rxId, required String doctorName}) {
    final appCtx = ref.read(appContextProvider);
    if (!appCtx.hasPermission('prescription.verify')) {
      state = state.copyWith(
        statusBanner: 'Permission denied: only licensed doctors may verify prescriptions.',
      );
      return false;
    }
    final updated = state.prescriptions.map((rx) {
      if (rx.id != rxId) return rx;
      return rx.copyWith(clinicianVerified: true, verifiedByDoctor: doctorName);
    }).toList();
    state = state.copyWith(
      prescriptions: updated,
      statusBanner:
          'Prescription verified & signed by $doctorName. Ready for QR PDF export.',
    );
    return true;
  }

  Future<int> exportLatestInvoicePdfBytes() async {
    final appCtx = ref.read(appContextProvider);
    final scoped = scopedInvoices();
    if (scoped.isEmpty) return 0;
    const exporter = OfflineDocumentExportService();
    final bytes = await exporter.buildInvoicePdf(
      invoice: scoped.first,
      hospitalName: appCtx.activeHospital.name,
      tenantName: appCtx.activeTenant.name,
    );
    state = state.copyWith(
      statusBanner:
          'Generated offline QR PDF for ${scoped.first.invoiceNumber} (${bytes.length} bytes).',
    );
    return bytes.length;
  }

  Future<void> dispatchTransactionalEmail({
    required String recipientEmail,
    required String subject,
    required String referenceId,
  }) async {
    final appCtx = ref.read(appContextProvider);
    final fn = ref.read(edgeFunctionServiceProvider);
    await fn.invoke(
      'send-transactional-email',
      body: <String, dynamic>{
        'tenant_id': appCtx.activeTenantId,
        'hospital_id': appCtx.activeHospitalId,
        'recipient_email': recipientEmail,
        'subject': subject,
        'html_body':
            '<p>Attached Helpster Care verified document ($referenceId).</p>',
        'template_type': state.activeModule.name.toUpperCase(),
        'reference_id': referenceId,
      },
    );
    state = state.copyWith(
      statusBanner: 'Email logged for $recipientEmail ($subject).',
    );
  }

  List<StudioInvoice> scopedInvoices() {
    final ctx = ref.read(appContextProvider);
    return ctx.isSuperAdmin
        ? state.invoices
        : state.invoices
              .where((i) => i.hospitalId == ctx.activeHospitalId)
              .toList();
  }

  List<BangladeshPrescription> scopedPrescriptions() {
    final ctx = ref.read(appContextProvider);
    return ctx.isSuperAdmin
        ? state.prescriptions
        : state.prescriptions
              .where((r) => r.hospitalId == ctx.activeHospitalId)
              .toList();
  }
}

final documentStudioProvider =
    NotifierProvider<DocumentStudioController, DocumentStudioState>(
      DocumentStudioController.new,
    );
