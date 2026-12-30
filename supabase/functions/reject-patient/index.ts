// Helpster Care — Patient Rejection Edge Function.
// Requires `patient.reject`, separation of duties, and a mandatory non-empty reason.

import { ok, fail } from "../_shared/response.ts";
import {
  handleCors,
  withCors,
  requireAuth,
  requirePermission,
  writeAuditLog,
} from "../_shared/auth.ts";

interface RejectInput {
  approval_id: string;
  patient_id: string;
  reason: string;
}

Deno.serve(async (req: Request): Promise<Response> => {
  const cors = handleCors(req);
  if (cors) return cors;

  const auth = await requireAuth(req);
  if (auth instanceof Response) return auth;

  const permErr = await requirePermission(auth, "patient.reject");
  if (permErr) return permErr;

  let body: RejectInput;
  try {
    body = (await req.json()) as RejectInput;
  } catch {
    return withCors(fail("INVALID_JSON", "Request body must be valid JSON.", 400));
  }

  const reason = (body.reason ?? "").trim();
  if (!body.approval_id || !body.patient_id || reason.length < 5) {
    return withCors(
      fail("VALIDATION_ERROR", "approval_id, patient_id, and a rejection reason (>= 5 chars) are required.", 400),
    );
  }

  const { data: existing } = await auth.client
    .from("approvals")
    .select("*")
    .eq("id", body.approval_id)
    .maybeSingle();

  if (!existing) {
    return withCors(fail("APPROVAL_NOT_FOUND", "Approval request not found or out of scope.", 404));
  }
  if (existing.requested_by === auth.userId) {
    return withCors(
      fail("SEPARATION_OF_DUTIES", "You cannot review a case that you submitted.", 403),
    );
  }

  const { data: updated, error } = await auth.client
    .from("approvals")
    .update({
      status: "REJECTED",
      reviewed_by: auth.userId,
      reviewed_at: new Date().toISOString(),
      decision_notes: reason,
    })
    .eq("id", body.approval_id)
    .select("*")
    .single();

  if (error || !updated) {
    return withCors(fail("REJECTION_FAILED", "Could not reject approval request.", 400));
  }

  await auth.client
    .from("patients")
    .update({ status: "REJECTED", updated_by: auth.userId })
    .eq("id", body.patient_id);

  await auth.client.from("approval_history").insert({
    approval_id: body.approval_id,
    actor_id: auth.userId,
    from_status: existing.status,
    to_status: "REJECTED",
    notes: reason,
  });

  await auth.client.from("activity_timeline").insert({
    patient_id: body.patient_id,
    actor_id: auth.userId,
    event_type: "REJECTION",
    description: `Case rejected: ${reason}`,
  });

  await writeAuditLog(auth, {
    action: "PATIENT_REJECTED",
    entity: "approvals",
    entityId: body.approval_id,
    oldValues: { status: existing.status },
    newValues: { status: "REJECTED", reason },
    edgeFunction: "reject-patient",
  });

  return withCors(ok({ approval: updated }, "Patient case rejected."));
});
