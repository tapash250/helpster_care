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
        hospitalId: 'hosp-dhaka-01',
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
          hospitalName: 'Dhaka Medical Charity Wing',
        ),
        throwsStateError,
      );

      final verifiedBytes = await exporter.buildPrescriptionPdf(
        prescription: unverified.copyWith(
          clinicianVerified: true,
          verifiedByDoctor: 'Dr. Tapash Paul',
        ),
        hospitalName: 'Dhaka Medical Charity Wing',
      );
      expect(verifiedBytes.length, greaterThan(500));
    });
  });

  group('Helpster Care v2.0.0 — Hospital-Isolated Staff Chat', () {
    test('non-Super-Admin staff can only see & message their own hospital', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      container
          .read(appContextProvider.notifier)
          .setActiveRole(
            'DOCTOR',
            permissions: const <String>{'chat.view', 'chat.send'},
          );
      container
          .read(appContextProvider.notifier)
          .switchHospital('hosp-dhaka-01');

      final chatCtrl = container.read(staffChatProvider.notifier);
      final threads = chatCtrl.getScopedThreads();
      expect(threads.every((t) => t.hospitalId == 'hosp-dhaka-01'), isTrue);

      final staff = chatCtrl.getScopedStaffDirectory();
      expect(staff.every((s) => s.hospitalId == 'hosp-dhaka-01'), isTrue);

      // Attempting to open another hospital's thread must throw StateError.
      expect(() => chatCtrl.openThread('thr-ctg-grp'), throwsStateError);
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
