/// Domain models for Helpster Care v2.0.0 Document Studio (Invoices, Reports,
/// Certificates, Bangladesh-aligned AI Prescriptions & Customizable Templates).
library;

import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

enum StudioModuleType { invoice, report, certificate, prescription }

@immutable
class StudioTemplate {
  const StudioTemplate({
    required this.id,
    required this.moduleType,
    required this.name,
    required this.styleKey,
    required this.primaryHex,
    required this.accentHex,
    required this.showQr,
    this.isDefault = false,
  });

  final String id;
  final StudioModuleType moduleType;
  final String name;
  final String styleKey;
  final String primaryHex;
  final String accentHex;
  final bool showQr;
  final bool isDefault;
}

@immutable
class InvoiceLineItem {
  const InvoiceLineItem({
    required this.description,
    required this.quantity,
    required this.unitPrice,
  });

  final String description;
  final int quantity;
  final double unitPrice;

  double get lineTotal => quantity * unitPrice;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'description': description,
    'quantity': quantity,
    'unit_price': unitPrice,
    'line_total': lineTotal,
  };
}

@immutable
class StudioInvoice {
  const StudioInvoice({
    required this.id,
    required this.hospitalId,
    required this.invoiceNumber,
    required this.clientName,
    required this.clientAddress,
    required this.items,
    required this.taxRate,
    required this.discountAmount,
    required this.paidAmount,
    required this.dueDate,
    required this.templateStyle,
    required this.qrHash,
    this.aiGenerated = false,
  });

  final String id;
  final String hospitalId;
  final String invoiceNumber;
  final String clientName;
  final String clientAddress;
  final List<InvoiceLineItem> items;
  final double taxRate;
  final double discountAmount;
  final double paidAmount;
  final String dueDate;
  final String templateStyle;
  final String qrHash;
  final bool aiGenerated;

  double get subtotal =>
      items.fold<double>(0, (sum, item) => sum + item.lineTotal);
  double get taxAmount => (subtotal * taxRate) / 100.0;
  double get totalAmount =>
      (subtotal + taxAmount - discountAmount).clamp(0, double.infinity);
  double get dueAmount => (totalAmount - paidAmount).clamp(0, double.infinity);

  String get paymentStatus {
    if (totalAmount > 0 && dueAmount <= 0.009) return 'PAID';
    if (paidAmount > 0) return 'PARTIAL';
    return 'DUE';
  }

  StudioInvoice copyWith({
    double? paidAmount,
    String? templateStyle,
    List<InvoiceLineItem>? items,
  }) {
    return StudioInvoice(
      id: id,
      hospitalId: hospitalId,
      invoiceNumber: invoiceNumber,
      clientName: clientName,
      clientAddress: clientAddress,
      items: items ?? this.items,
      taxRate: taxRate,
      discountAmount: discountAmount,
      paidAmount: paidAmount ?? this.paidAmount,
      dueDate: dueDate,
      templateStyle: templateStyle ?? this.templateStyle,
      qrHash: qrHash,
      aiGenerated: aiGenerated,
    );
  }
}

@immutable
class PrescriptionMedication {
  const PrescriptionMedication({
    required this.genericName,
    required this.dose,
    required this.frequency,
    required this.duration,
    required this.route,
    required this.instructions,
  });

  final String genericName;
  final String dose;
  final String frequency;
  final String duration;
  final String route;
  final String instructions;
}

/// Bangladesh-aligned structured clinical prescription (temp 0.25, generic drug names).
@immutable
class BangladeshPrescription {
  const BangladeshPrescription({
    required this.id,
    required this.hospitalId,
    required this.rxNumber,
    required this.patientName,
    required this.patientAge,
    required this.probableDiagnosis,
    required this.differentialDiagnosis,
    required this.investigationPlan,
    required this.treatmentPlan,
    required this.redFlags,
    required this.followUpAdvice,
    required this.templateStyle,
    required this.qrHash,
    this.aiAssisted = true,
    this.clinicianVerified = false,
    this.verifiedByDoctor,
  });

  final String id;
  final String hospitalId;
  final String rxNumber;
  final String patientName;
  final int patientAge;
  final String probableDiagnosis;
  final List<String> differentialDiagnosis;
  final List<String> investigationPlan;
  final List<PrescriptionMedication> treatmentPlan;
  final List<String> redFlags;
  final String followUpAdvice;
  final String templateStyle;
  final String qrHash;
  final bool aiAssisted;
  final bool clinicianVerified;
  final String? verifiedByDoctor;

  BangladeshPrescription copyWith({
    bool? clinicianVerified,
    String? verifiedByDoctor,
    String? templateStyle,
  }) {
    return BangladeshPrescription(
      id: id,
      hospitalId: hospitalId,
      rxNumber: rxNumber,
      patientName: patientName,
      patientAge: patientAge,
      probableDiagnosis: probableDiagnosis,
      differentialDiagnosis: differentialDiagnosis,
      investigationPlan: investigationPlan,
      treatmentPlan: treatmentPlan,
      redFlags: redFlags,
      followUpAdvice: followUpAdvice,
      templateStyle: templateStyle ?? this.templateStyle,
      qrHash: qrHash,
      aiAssisted: aiAssisted,
      clinicianVerified: clinicianVerified ?? this.clinicianVerified,
      verifiedByDoctor: verifiedByDoctor ?? this.verifiedByDoctor,
    );
  }
}

@immutable
class StudioCertificate {
  const StudioCertificate({
    required this.id,
    required this.hospitalId,
    required this.certificateNumber,
    required this.recipientName,
    required this.title,
    required this.bodyText,
    required this.issuerName,
    required this.issuedDate,
    required this.templateStyle,
    required this.qrHash,
  });

  final String id;
  final String hospitalId;
  final String certificateNumber;
  final String recipientName;
  final String title;
  final String bodyText;
  final String issuerName;
  final String issuedDate;
  final String templateStyle;
  final String qrHash;
}

@immutable
class StudioReport {
  const StudioReport({
    required this.id,
    required this.hospitalId,
    required this.reportNumber,
    required this.reportType,
    required this.title,
    required this.periodRange,
    required this.summary,
    required this.metrics,
    required this.templateStyle,
    required this.qrHash,
  });

  final String id;
  final String hospitalId;
  final String reportNumber;
  final String reportType;
  final String title;
  final String periodRange;
  final String summary;
  final Map<String, String> metrics;
  final String templateStyle;
  final String qrHash;
}

/// Computes a deterministic verification hash embedded in every QR-coded PDF.
String buildDocumentQrHash(String documentNumber, String subject) {
  final digest = sha256.convert(utf8.encode('HC:$documentNumber:$subject'));
  return digest.toString().substring(0, 24).toUpperCase();
}
