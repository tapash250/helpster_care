// Helpster Care v2.0.0 — Bangladesh Payment Recording Edge Function.
// Supports Cash (with automatic tendered/change calculation), bKash, Nagad, and Card.
// Database trigger `trg_payments_reconcile_invoice` reconciles invoice status atomically.

import { ok, fail } from "../_shared/response.ts";
import {
  handleCors,
  withCors,
  requireAuth,
  requirePermission,
  requireHospitalAccess,
  writeAuditLog,
} from "../_shared/auth.ts";

const VALID_METHODS = new Set(["CASH", "BKASH", "NAGAD", "CARD"]);

interface RecordPaymentInput {
  tenant_id: string;
  hospital_id: string;
  invoice_id: string;
  patient_id?: string | null;
  method: string;
  amount: number;
  tendered_amount?: number | null;
  transaction_ref?: string | null;
  payer_phone?: string | null;
  notes?: string | null;
}

Deno.serve(async (req: Request): Promise<Response> => {
  const cors = handleCors(req);
  if (cors) return cors;

  const auth = await requireAuth(req);
  if (auth instanceof Response) return auth;

  const permErr = await requirePermission(auth, "payment.record");
  if (permErr) return permErr;

  let body: RecordPaymentInput;
  try {
    body = (await req.json()) as RecordPaymentInput;
  } catch {
    return withCors(fail("INVALID_JSON", "Request body must be valid JSON.", 400));
  }

  const method = (body.method ?? "").trim().toUpperCase();
  if (!VALID_METHODS.has(method)) {
    return withCors(fail("INVALID_PAYMENT_METHOD", "Method must be CASH, BKASH, NAGAD, or CARD.", 400));
  }
  if (!body.tenant_id || !body.hospital_id || !body.invoice_id) {
    return withCors(fail("VALIDATION_ERROR", "tenant_id, hospital_id, and invoice_id are required.", 400));
  }
  if (typeof body.amount !== "number" || body.amount <= 0) {
    return withCors(fail("INVALID_AMOUNT", "Payment amount must be greater than zero.", 400));
  }

  const hospErr = await requireHospitalAccess(auth, body.hospital_id);
  if (hospErr) return hospErr;

  let changeAmount = 0;
  if (method === "CASH" && body.tendered_amount != null) {
    if (body.tendered_amount < body.amount) {
      return withCors(fail("INSUFFICIENT_TENDER", "Tendered cash amount is less than payment amount.", 400));
    }
    changeAmount = Number((body.tendered_amount - body.amount).toFixed(2));
  } else if ((method === "BKASH" || method === "NAGAD") && !body.transaction_ref?.trim()) {
    return withCors(fail("MISSING_TXN_REF", `${method} payments require a transaction reference (TrxID).`, 400));
  }

  const receiptNumber = `RCP-${new Date().getFullYear()}-${crypto.randomUUID().slice(0, 6).toUpperCase()}`;

  const { data: payment, error } = await auth.client
    .from("payments")
    .insert({
      tenant_id: body.tenant_id,
      hospital_id: body.hospital_id,
      invoice_id: body.invoice_id,
      patient_id: body.patient_id ?? null,
      receipt_number: receiptNumber,
      method,
      amount: body.amount,
      tendered_amount: body.tendered_amount ?? null,
      change_amount: changeAmount,
      transaction_ref: body.transaction_ref?.trim() ?? null,
      payer_phone: body.payer_phone?.trim() ?? null,
      status: "COMPLETED",
      notes: body.notes?.trim() ?? null,
      created_by: auth.userId,
      updated_by: auth.userId,
    })
    .select("*")
    .single();

  if (error || !payment) {
    return withCors(fail("PAYMENT_FAILED", "Could not record payment for this invoice.", 400));
  }

  const { data: invoice } = await auth.client
    .from("invoices")
    .select("id, invoice_number, total_amount, paid_amount, due_amount, payment_status")
    .eq("id", body.invoice_id)
    .maybeSingle();

  await writeAuditLog(auth, {
    action: "PAYMENT_RECORDED",
    entity: "payments",
    entityId: String(payment.id),
    newValues: { receipt_number: receiptNumber, method, amount: body.amount, change_amount: changeAmount },
    edgeFunction: "record-payment",
  });

  return withCors(ok({ payment, invoice }, "Payment recorded and invoice reconciled."));
});
