import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:helpster_care/core/services/tenant_context_provider.dart';
import 'package:helpster_care/features/ai_copilot/controllers/ai_copilot_controller.dart';
import 'package:helpster_care/features/document_studio/controllers/document_studio_controller.dart';
import 'package:helpster_care/features/document_studio/models/studio_models.dart';
import 'package:helpster_care/features/document_studio/services/offline_pdf_export_service.dart';
import 'package:helpster_care/features/payments/controllers/payment_controller.dart';
import 'package:helpster_care/features/staff_chat/controllers/staff_chat_controller.dart';

void main() {
  group('Helpster Care v2.0.0 — Document Studio & Bangladesh Payments', () {
    test('starts with zero mock invoices, reports, certificates, prescriptions, and payments', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final studio = container.read(documentStudioProvider);
      expect(studio.invoices, isEmpty);
      expect(studio.reports, isEmpty);
      expect(studio.certificates, isEmpty);
      expect(studio.prescriptions, isEmpty);
      expect(studio.templates, isNotEmpty); // UI templates preserved

      final receipts = container.read(paymentsProvider);
      expect(receipts, isEmpty);
    });

    test(
      'calculates cash tendered change accurately and rejects short tender',
      () {
        expect(
          calculateCashChange(amountDue: 1250, tenderedAmount: 1500),
          250.0,
        );
        expect(calculateCashChange(amountDue: 1250, tenderedAmount: 1250), 0.0);
        expect(
          calculateCashChange(amountDue: 1250, tenderedAmount: 1000),
          isNull,
        );
      },
    );

    test(
      'reconciles invoice payment status from DUE -> PARTIAL -> PAID',
      () async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        container.read(appContextProvider.notifier).setActiveRole('ADMIN');

        final studioCtrl = container.read(documentStudioProvider.notifier);
        final inv = studioCtrl.createInvoice(
          clientName: 'Test Beneficiary',
          clientAddress: 'Dhaka',
          items: const <InvoiceLineItem>[
            InvoiceLineItem(
              description: 'Ward Fee',
              quantity: 2,
              unitPrice: 1000,
            ),
          ],
        );
        expect(inv.totalAmount, 2000);
        expect(inv.paymentStatus, 'DUE');

        final payCtrl = container.read(paymentsProvider.notifier);
        final err1 = await payCtrl.recordPayment(
          invoiceId: inv.id,
          invoiceNumber: inv.invoiceNumber,
          method: BangladeshPaymentMethod.cash,
          amount: 800,
          tenderedAmount: 1000,
        );
        expect(err1, isNull);
        var updated = container
            .read(documentStudioProvider)
            .invoices
            .firstWhere((i) => i.id == inv.id);
        expect(updated.paymentStatus, 'PARTIAL');
        expect(updated.dueAmount, 1200);

        final err2 = await payCtrl.recordPayment(
          invoiceId: inv.id,
          invoiceNumber: inv.invoiceNumber,
          method: BangladeshPaymentMethod.bkash,
          amount: 1200,
          transactionRef: 'BKS999111',
        );
        expect(err2, isNull);
        updated = container
            .read(documentStudioProvider)
            .invoices
            .firstWhere((i) => i.id == inv.id);
        expect(updated.paymentStatus, 'PAID');
        expect(updated.dueAmount, 0);
      },
    );

    test('blocks offline PDF export for unverified AI prescription', () async {
      const exporter = OfflineDocumentExportService();
      const unverified = BangladeshPrescription(
        id: 'rx-test',
        hospitalId: 'hosp-test-01',
        rxNumber: 'RX-2026-9999',
        patientName: 'Test Patient',
        patientAge: 35,
        probableDiagnosis: 'Viral Fever',
        differentialDiagnosis: <String>['Dengue'],
        investigationPlan: <String>['CBC', 'NS1 Antigen'],
        treatmentPlan: <PrescriptionMedication>[
          PrescriptionMedication(
            genericName: 'Paracetamol',
            dose: '500 mg',
            frequency: 'TID',
            duration: '5 days',
            route: 'Oral',
            instructions: 'After meal',
          ),
        ],
        redFlags: <String>['Bleeding', 'Persistent vomiting'],
        followUpAdvice: 'Review in 48 hours',
        templateStyle: 'doctor_classic',
        qrHash: 'ABCDEF1234567890ABCDEF12',
        clinicianVerified: false,
      );

      expect(
        () => exporter.buildPrescriptionPdf(
          prescription: unverified,
          hospitalName: 'Test Charity Hospital',
        ),
        throwsStateError,
      );

      final verifiedBytes = await exporter.buildPrescriptionPdf(
        prescription: unverified.copyWith(
          clinicianVerified: true,
          verifiedByDoctor: 'Dr. Test Clinician',
        ),
        hospitalName: 'Test Charity Hospital',
      );
      expect(verifiedBytes.length, greaterThan(500));
    });
  });

  group('Helpster Care v2.0.0 — Hospital-Isolated Staff Chat', () {
    test('starts with zero mock staff/threads and enforces hospital isolation', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final initialChat = container.read(staffChatProvider);
      expect(initialChat.staffDirectory, isEmpty);
      expect(initialChat.threads, isEmpty);
      expect(initialChat.messagesByThread, isEmpty);

      final ctxCtrl = container.read(appContextProvider.notifier);
      ctxCtrl.setHospitals(const <HospitalOption>[
        HospitalOption(
          id: 'hosp-1',
          tenantId: 'tenant-1',
          code: 'H1',
          name: 'Hospital One',
          division: 'Dhaka',
          totalBeds: 10,
          occupiedBeds: 2,
          openIcuBeds: 1,
        ),
        HospitalOption(
          id: 'hosp-2',
          tenantId: 'tenant-1',
          code: 'H2',
          name: 'Hospital Two',
          division: 'Sylhet',
          totalBeds: 10,
          occupiedBeds: 2,
          openIcuBeds: 1,
        ),
      ]);
      ctxCtrl.setActiveRole('SUPER_ADMIN');
      ctxCtrl.switchHospital('hosp-2');

      final chatCtrl = container.read(staffChatProvider.notifier);
      final h2Thread = chatCtrl.createHospitalGroup(
        title: 'H2 Rounds',
        memberNames: const <String>['Clinician B'],
      );

      // Switch to non-super-admin Doctor locked to hosp-1.
      ctxCtrl.switchHospital('hosp-1');
      ctxCtrl.setActiveRole(
        'DOCTOR',
        permissions: const <String>{'chat.view', 'chat.send'},
      );

      final scopedThreads = chatCtrl.getScopedThreads();
      expect(scopedThreads.every((t) => t.hospitalId == 'hosp-1'), isTrue);
      expect(() => chatCtrl.openThread(h2Thread.id), throwsStateError);
    });
  });

  group('Helpster Care v2.0.0 — AI Tool Registry & Voice Parser', () {
    test('accepts whitelisted tools and rejects disallowed tools', () {
      final okTool = parseVoiceCommandToTool(
        'Generate hospital invoice for patient',
      );
      expect(okTool.tool, 'fill_invoice_form');

      final rxTool = parseVoiceCommandToTool(
        'Create Bangladesh generic prescription',
      );
      expect(rxTool.tool, 'generate_prescription');

      expect(
        () => validateAiToolCall(<String, dynamic>{
          'intent': 'drop_tables',
          'tool': 'execute_raw_sql',
          'parameters': <String, dynamic>{},
        }),
        throwsArgumentError,
      );
    });

    test('contains all 10 official Helpster AI modules', () {
      expect(AiCopilotController.officialModules.length, 10);
    });
  });
}
