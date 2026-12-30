/// Bangladesh payment rails domain models & Riverpod 3 controller (Cash w/ change
/// calculator, bKash, Nagad, Card + automatic invoice reconciliation).
library;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:helpster_care/core/services/edge_function_service.dart';
import 'package:helpster_care/core/services/tenant_context_provider.dart';
import 'package:helpster_care/features/document_studio/controllers/document_studio_controller.dart';

enum BangladeshPaymentMethod { cash, bkash, nagad, card }

extension BangladeshPaymentMethodX on BangladeshPaymentMethod {
  String get code => name.toUpperCase();

  String get displayLabel {
    switch (this) {
      case BangladeshPaymentMethod.cash:
        return 'Cash';
      case BangladeshPaymentMethod.bkash:
        return 'bKash';
      case BangladeshPaymentMethod.nagad:
        return 'Nagad';
      case BangladeshPaymentMethod.card:
        return 'Card';
    }
  }
}

@immutable
class PaymentReceipt {
  const PaymentReceipt({
    required this.id,
    required this.hospitalId,
    required this.invoiceId,
    required this.invoiceNumber,
    required this.receiptNumber,
    required this.method,
    required this.amount,
    required this.tenderedAmount,
    required this.changeAmount,
    required this.paidAt,
    this.transactionRef,
    this.payerPhone,
    this.queuedOffline = false,
  });

  final String id;
  final String hospitalId;
  final String invoiceId;
  final String invoiceNumber;
  final String receiptNumber;
  final BangladeshPaymentMethod method;
  final double amount;
  final double? tenderedAmount;
  final double changeAmount;
  final String paidAt;
  final String? transactionRef;
  final String? payerPhone;
  final bool queuedOffline;
}

/// Pure calculator for Cash tendered change (returns null if tendered < amount).
double? calculateCashChange({
  required double amountDue,
  required double tenderedAmount,
}) {
  if (amountDue <= 0 || tenderedAmount < amountDue) return null;
  return double.parse((tenderedAmount - amountDue).toStringAsFixed(2));
}

class PaymentsController extends Notifier<List<PaymentReceipt>> {
  @override
  List<PaymentReceipt> build() {
    return const <PaymentReceipt>[
      PaymentReceipt(
        id: 'pay-01',
        hospitalId: 'hosp-dhaka-01',
        invoiceId: 'inv-1001',
        invoiceNumber: 'INV-2026-0001',
        receiptNumber: 'RCP-2026-8F41C2',
        method: BangladeshPaymentMethod.bkash,
        amount: 4500,
        tenderedAmount: null,
        changeAmount: 0,
        transactionRef: 'BKS9K2L8M1',
        payerPhone: '01711-000123',
        paidAt: '2026-12-30 10:05',
      ),
    ];
  }

  /// Records a Cash/bKash/Nagad/Card payment, validates constraints, reconciles
  /// the linked invoice, and invokes the `record-payment` Edge Function.
  Future<String?> recordPayment({
    required String invoiceId,
    required String invoiceNumber,
    required BangladeshPaymentMethod method,
    required double amount,
    double? tenderedAmount,
    String? transactionRef,
    String? payerPhone,
  }) async {
    final appCtx = ref.read(appContextProvider);
    if (!appCtx.hasPermission('payment.record')) {
      return 'Permission denied: payment.record is required.';
    }
    if (amount <= 0) {
      return 'Payment amount must be greater than zero.';
    }

    double change = 0;
    if (method == BangladeshPaymentMethod.cash && tenderedAmount != null) {
      final computed = calculateCashChange(
        amountDue: amount,
        tenderedAmount: tenderedAmount,
      );
      if (computed == null) {
        return 'Tendered cash is less than the payment amount.';
      }
      change = computed;
    } else if ((method == BangladeshPaymentMethod.bkash ||
            method == BangladeshPaymentMethod.nagad) &&
        (transactionRef == null || transactionRef.trim().isEmpty)) {
      return '${method.displayLabel} requires a Transaction ID (TrxID).';
    }

    final receiptNo =
        'RCP-${DateTime.now().year}-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';

    final receipt = PaymentReceipt(
      id: 'pay-${DateTime.now().millisecondsSinceEpoch}',
      hospitalId: appCtx.activeHospitalId,
      invoiceId: invoiceId,
      invoiceNumber: invoiceNumber,
      receiptNumber: receiptNo,
      method: method,
      amount: amount,
      tenderedAmount: tenderedAmount,
      changeAmount: change,
      transactionRef: transactionRef?.trim(),
      payerPhone: payerPhone?.trim(),
      paidAt: DateTime.now()
          .toIso8601String()
          .substring(0, 16)
          .replaceAll('T', ' '),
      queuedOffline: appCtx.isOffline,
    );

    state = <PaymentReceipt>[receipt, ...state];

    // Reconcile linked invoice automatically in Document Studio.
    ref
        .read(documentStudioProvider.notifier)
        .applyPaymentToInvoice(invoiceId, amount);

    if (appCtx.isOffline) {
      ref.read(appContextProvider.notifier).incrementPendingSync();
    } else {
      await ref
          .read(edgeFunctionServiceProvider)
          .invoke(
            'record-payment',
            body: <String, dynamic>{
              'tenant_id': appCtx.activeTenantId,
              'hospital_id': appCtx.activeHospitalId,
              'invoice_id': invoiceId,
              'method': method.code,
              'amount': amount,
              'tendered_amount': tenderedAmount,
              'transaction_ref': transactionRef?.trim(),
              'payer_phone': payerPhone?.trim(),
            },
          );
    }
    return null;
  }
}

final paymentsProvider =
    NotifierProvider<PaymentsController, List<PaymentReceipt>>(
      PaymentsController.new,
    );
