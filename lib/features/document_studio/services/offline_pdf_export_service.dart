/// Offline client-side PDF + QR verification code generator & Bulk ZIP packager
/// (AGENTS.md §6B — works 100% offline with zero cloud round-trips).
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'package:helpster_care/features/document_studio/models/studio_models.dart';

class OfflineDocumentExportService {
  const OfflineDocumentExportService();

  /// Generates a print-ready offline PDF invoice with embedded verification QR code.
  Future<Uint8List> buildInvoicePdf({
    required StudioInvoice invoice,
    required String hospitalName,
    required String tenantName,
  }) async {
    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (pw.Context ctx) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        tenantName,
                        style: const pw.TextStyle(
                          fontSize: 18,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.Text(
                        hospitalName,
                        style: const pw.TextStyle(fontSize: 11),
                      ),
                      pw.SizedBox(height: 6),
                      pw.Text(
                        'INVOICE ${invoice.invoiceNumber} (${invoice.templateStyle.toUpperCase()})',
                        style: const pw.TextStyle(
                          fontSize: 12,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  pw.Column(
                    children: [
                      pw.BarcodeWidget(
                        barcode: pw.Barcode.qrCode(),
                        data:
                            'https://verify.helpstercare.org/doc/${invoice.invoiceNumber}?h=${invoice.qrHash}',
                        width: 68,
                        height: 68,
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        invoice.qrHash.substring(0, 12),
                        style: const pw.TextStyle(fontSize: 7),
                      ),
                    ],
                  ),
                ],
              ),
              pw.Divider(height: 20),
              pw.Text(
                'Bill To: ${invoice.clientName}',
                style: const pw.TextStyle(fontWeight: pw.FontWeight.bold),
              ),
              pw.Text(invoice.clientAddress),
              pw.Text(
                'Due Date: ${invoice.dueDate}  |  Status: ${invoice.paymentStatus}',
              ),
              pw.SizedBox(height: 16),
              pw.TableHelper.fromTextArray(
                headers: const <String>[
                  'Item',
                  'Qty',
                  'Rate (BDT)',
                  'Total (BDT)',
                ],
                data: invoice.items
                    .map(
                      (i) => <String>[
                        i.description,
                        '${i.quantity}',
                        i.unitPrice.toStringAsFixed(2),
                        i.lineTotal.toStringAsFixed(2),
                      ],
                    )
                    .toList(),
              ),
              pw.SizedBox(height: 16),
              pw.Align(
                alignment: pw.Alignment.centerRight,
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      'Subtotal: BDT ${invoice.subtotal.toStringAsFixed(2)}',
                    ),
                    pw.Text(
                      'Tax (${invoice.taxRate}%): BDT ${invoice.taxAmount.toStringAsFixed(2)}',
                    ),
                    pw.Text(
                      'Discount: -BDT ${invoice.discountAmount.toStringAsFixed(2)}',
                    ),
                    pw.Text(
                      'Total: BDT ${invoice.totalAmount.toStringAsFixed(2)}',
                      style: const pw.TextStyle(
                        fontSize: 13,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      'Paid: BDT ${invoice.paidAmount.toStringAsFixed(2)}',
                    ),
                    pw.Text('Due: BDT ${invoice.dueAmount.toStringAsFixed(2)}'),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
    return doc.save();
  }

  /// Generates a clinician-verified Bangladesh generic-drug Prescription PDF with QR code.
  ///
  /// Throws [StateError] if [prescription.clinicianVerified] is false (AGENTS.md §2).
  Future<Uint8List> buildPrescriptionPdf({
    required BangladeshPrescription prescription,
    required String hospitalName,
  }) async {
    if (!prescription.clinicianVerified) {
      throw StateError(
        'Cannot export unverified AI prescription. Licensed clinician verification is mandatory.',
      );
    }

    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (pw.Context ctx) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        hospitalName,
                        style: const pw.TextStyle(
                          fontSize: 16,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.Text(
                        'Rx No: ${prescription.rxNumber}  |  Verified by: ${prescription.verifiedByDoctor ?? 'Licensed Physician'}',
                      ),
                    ],
                  ),
                  pw.BarcodeWidget(
                    barcode: pw.Barcode.qrCode(),
                    data:
                        'https://verify.helpstercare.org/rx/${prescription.rxNumber}?h=${prescription.qrHash}',
                    width: 60,
                    height: 60,
                  ),
                ],
              ),
              pw.Divider(height: 16),
              pw.Text(
                'Patient: ${prescription.patientName} (Age ${prescription.patientAge})',
                style: const pw.TextStyle(fontWeight: pw.FontWeight.bold),
              ),
              pw.Text('Probable Diagnosis: ${prescription.probableDiagnosis}'),
              pw.SizedBox(height: 10),
              pw.Text(
                'Rx - Treatment Plan (Generic Nomenclature - Bangladesh STG):',
                style: const pw.TextStyle(fontWeight: pw.FontWeight.bold),
              ),
              ...prescription.treatmentPlan.map(
                (m) => pw.Padding(
                  padding: const pw.EdgeInsets.only(top: 4),
                  child: pw.Text(
                    '* ${m.genericName} ${m.dose} (${m.route}) - ${m.frequency} x ${m.duration} [${m.instructions}]',
                  ),
                ),
              ),
              pw.SizedBox(height: 10),
              pw.Text(
                'Investigations: ${prescription.investigationPlan.join(', ')}',
              ),
              pw.SizedBox(height: 6),
              pw.Text('Red Flags: ${prescription.redFlags.join(' | ')}'),
              pw.SizedBox(height: 6),
              pw.Text('Follow-up Advice: ${prescription.followUpAdvice}'),
            ],
          );
        },
      ),
    );
    return doc.save();
  }

  /// Packages multiple offline documents (PDFs + JSON manifest) into a single Bulk ZIP archive.
  Uint8List buildBulkZipArchive(Map<String, Uint8List> namedFiles) {
    final archive = Archive();
    for (final entry in namedFiles.entries) {
      archive.addFile(ArchiveFile(entry.key, entry.value.length, entry.value));
    }
    final manifest = utf8.encode(
      jsonEncode(<String, dynamic>{
        'generator': 'Helpster Care v2.0.0 Offline Studio',
        'exported_at': DateTime.now().toIso8601String(),
        'file_count': namedFiles.length,
        'files': namedFiles.keys.toList(),
      }),
    );
    archive.addFile(ArchiveFile('manifest.json', manifest.length, manifest));
    final encoded = ZipEncoder().encode(archive);
    return Uint8List.fromList(encoded);
  }
}
