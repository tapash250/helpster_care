import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:helpster_care/app/theme/spacing.dart';
import 'package:helpster_care/app/theme/theme_extensions.dart';
import 'package:helpster_care/core/services/tenant_context_provider.dart';
import 'package:helpster_care/features/document_studio/controllers/document_studio_controller.dart';
import 'package:helpster_care/features/payments/controllers/payment_controller.dart';
import 'package:helpster_care/shared/widgets/permission_gate.dart';

/// Bangladesh-Ready Payments & Receipt Screen (Cash + change calculator, bKash, Nagad, Card).
class PaymentsScreen extends ConsumerStatefulWidget {
  const PaymentsScreen({super.key});

  @override
  ConsumerState<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends ConsumerState<PaymentsScreen> {
  BangladeshPaymentMethod _method = BangladeshPaymentMethod.cash;
  final TextEditingController _amountCtrl = TextEditingController(text: '2200');
  final TextEditingController _tenderedCtrl = TextEditingController(
    text: '2500',
  );
  final TextEditingController _trxCtrl = TextEditingController();
  final TextEditingController _phoneCtrl = TextEditingController();
  String? _selectedInvoiceId;

  @override
  void dispose() {
    _amountCtrl.dispose();
    _tenderedCtrl.dispose();
    _trxCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appCtx = ref.watch(appContextProvider);
    final receipts = ref.watch(paymentsProvider);
    final studio = ref.watch(documentStudioProvider);
    final theme = Theme.of(context);
    final semantic = context.helpsterColors;

    final scopedInvoices = appCtx.isSuperAdmin
        ? studio.invoices
        : studio.invoices
              .where((i) => i.hospitalId == appCtx.activeHospitalId)
              .toList();
    final scopedReceipts = appCtx.isSuperAdmin
        ? receipts
        : receipts
              .where((r) => r.hospitalId == appCtx.activeHospitalId)
              .toList();

    final selectedInvoice = scopedInvoices.isEmpty
        ? null
        : scopedInvoices.firstWhere(
            (i) => i.id == _selectedInvoiceId,
            orElse: () => scopedInvoices.first,
          );

    final amount = double.tryParse(_amountCtrl.text.trim()) ?? 0;
    final tendered = double.tryParse(_tenderedCtrl.text.trim()) ?? 0;
    final change = _method == BangladeshPaymentMethod.cash
        ? calculateCashChange(amountDue: amount, tenderedAmount: tendered)
        : null;

    return PermissionGate(
      permission: 'payment.view',
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Record Payment (${appCtx.activeHospital.code})',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  if (selectedInvoice != null)
                    DropdownButtonFormField<String>(
                      initialValue: selectedInvoice.id,
                      decoration: const InputDecoration(
                        labelText: 'Linked Invoice',
                      ),
                      items: scopedInvoices
                          .map(
                            (inv) => DropdownMenuItem<String>(
                              value: inv.id,
                              child: Text(
                                '${inv.invoiceNumber} — Due BDT ${inv.dueAmount.toStringAsFixed(0)} (${inv.clientName})',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (val) =>
                          setState(() => _selectedInvoiceId = val),
                    ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    children: BangladeshPaymentMethod.values.map((m) {
                      return ChoiceChip(
                        label: Text(m.displayLabel),
                        selected: _method == m,
                        onSelected: (_) => setState(() => _method = m),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextField(
                    controller: _amountCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Payment Amount (BDT)',
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  if (_method == BangladeshPaymentMethod.cash) ...[
                    TextField(
                      controller: _tenderedCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Cash Tendered (BDT)',
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      change == null
                          ? 'Enter tendered amount >= payment amount'
                          : 'Change to Return: BDT ${change.toStringAsFixed(2)}',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: change == null
                            ? semantic.warning
                            : semantic.success,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ] else ...[
                    TextField(
                      controller: _trxCtrl,
                      decoration: InputDecoration(
                        labelText:
                            '${_method.displayLabel} Transaction Ref / TrxID',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextField(
                      controller: _phoneCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Payer Mobile / Card Last 4',
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  FilledButton.icon(
                    onPressed: selectedInvoice == null
                        ? null
                        : () async {
                            final err = await ref
                                .read(paymentsProvider.notifier)
                                .recordPayment(
                                  invoiceId: selectedInvoice.id,
                                  invoiceNumber: selectedInvoice.invoiceNumber,
                                  method: _method,
                                  amount: amount,
                                  tenderedAmount:
                                      _method == BangladeshPaymentMethod.cash
                                      ? tendered
                                      : null,
                                  transactionRef: _trxCtrl.text,
                                  payerPhone: _phoneCtrl.text,
                                );
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  err ??
                                      'Payment recorded & ${selectedInvoice.invoiceNumber} reconciled.',
                                ),
                              ),
                            );
                          },
                    icon: const Icon(Icons.payments_rounded),
                    label: const Text('Record & Reconcile Payment'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Recent Receipts (${scopedReceipts.length})',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          ...scopedReceipts.map((r) {
            return Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: semantic.success.withValues(alpha: 0.16),
                  child: Icon(Icons.receipt_rounded, color: semantic.success),
                ),
                title: Text(
                  '${r.receiptNumber} • BDT ${r.amount.toStringAsFixed(0)} (${r.method.displayLabel})',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  'Invoice: ${r.invoiceNumber} • ${r.paidAt}'
                  '${r.changeAmount > 0 ? ' • Change BDT ${r.changeAmount.toStringAsFixed(0)}' : ''}'
                  '${r.transactionRef != null && r.transactionRef!.isNotEmpty ? ' • Ref: ${r.transactionRef}' : ''}',
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
