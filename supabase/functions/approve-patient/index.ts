// Helpster Care — Patient Approval Edge Function.
// Enforces separation of duties (approver != submitter), requires `patient.approve`,
// updates approval + patient status, logs timeline, notification, and immutable audit.

import { ok, fail } from "../_shared/response.ts";
import {
  handleCors,
  withCors,
  requireAuth,
  requirePermission,
  writeAuditLog,
} from "../_shared/auth.ts";

interface ApproveInput {
  approval_id: string;
  patient_id: string;
  notes?: string;
}

Deno.serve(async (req: Request): Promise<Response> => {
  const cors = handleCors(req);
  if (cors) return cors;

  const auth = await requireAuth(req);
  if (auth instanceof Response) return auth;

  const permErr = await requirePermission(auth, "patient.approve");
  if (permErr) return permErr;

  let body: ApproveInput;
  try {
    body = (await req.json()) as ApproveInput;
  } catch {
    return withCors(fail("INVALID_JSON", "Request body must be valid JSON.", 400));
  }

  if (!body.approval_id || !body.patient_id) {
    return withCors(fail("VALIDATION_ERROR", "approval_id and patient_id are required.", 400));
  }

  const { data: existing, error: fetchErr } = await auth.client
    .from("approvals")
    .select("*")
    .eq("id", body.approval_id)
    .maybeSingle();

  if (fetchErr || !existing) {
    return withCors(fail("APPROVAL_NOT_FOUND", "Approval request not found or out of scope.", 404));
  }
  if (existing.requested_by === auth.userId) {
    return withCors(
      fail("SEPARATION_OF_DUTIES", "You cannot approve a case that you submitted.", 403),
    );
  }

  const nowIso = new Date().toISOString();
  const { data: updated, error: updErr } = await auth.client
    .from("approvals")
    .update({
      status: "APPROVED",
      reviewed_by: auth.userId,
      reviewed_at: nowIso,
      decision_notes: body.notes?.trim() ?? "Approved",
    })
    .eq("id", body.approval_id)
    .select("*")
    .single();

  if (updErr || !updated) {
    return withCors(fail("APPROVAL_UPDATE_FAILED", "Could not approve request.", 400));
  }

  await auth.client
    .from("patients")
    .update({ status: "APPROVED", updated_by: auth.userId })
    .eq("id", body.patient_id);

  await auth.client.from("approval_history").insert({
    approval_id: body.approval_id,
    actor_id: auth.userId,
    from_status: existing.status,
    to_status: "APPROVED",
    notes: body.notes?.trim() ?? null,
  });

  await auth.client.from("activity_timeline").insert({
    patient_id: body.patient_id,
    actor_id: auth.userId,
    event_type: "APPROVAL",
    description: `Case approved. ${body.notes?.trim() ?? ""}`.trim(),
  });

  if (existing.requested_by) {
    await auth.client.from("notifications").insert({
      recipient_id: existing.requested_by,
      title: "Patient Case Approved",
      body: "Your submitted patient approval request has been approved.",
      severity: "INFO",
      is_read: false,
    });
  }

  await writeAuditLog(auth, {
    action: "PATIENT_APPROVED",
    entity: "approvals",
    entityId: body.approval_id,
    oldValues: { status: existing.status },
    newValues: { status: "APPROVED", patient_id: body.patient_id },
    edgeFunction: "approve-patient",
  });

  return withCors(ok({ approval: updated }, "Patient case approved."));
});
